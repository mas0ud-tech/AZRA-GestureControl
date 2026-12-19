
#import "AZCameraManager.h"
#import "AZGestureEngine.h"

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>

@interface AZCameraManager () <AVCaptureVideoDataOutputSampleBufferDelegate>

@property (nonatomic, readwrite, getter=isRunning) BOOL running;

@property (nonatomic, strong) AVCaptureSession *captureSession;
@property (nonatomic, strong) dispatch_queue_t cameraQueue;

@property (nonatomic, assign) CFTimeInterval lastFrameProcessingTime;

@end

@implementation AZCameraManager

+ (instancetype)sharedManager {

    static AZCameraManager *manager;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        manager = [[AZCameraManager alloc] init];
    });

    return manager;
}

- (instancetype)init {

    self = [super init];

    if (self) {

        _cameraQueue = dispatch_queue_create(
            "com.azra.gesturecontrol.camera",
            DISPATCH_QUEUE_SERIAL
        );

        _running = NO;
        _lastFrameProcessingTime = 0;
    }

    return self;
}

- (BOOL)isCameraAuthorized {

    AVAuthorizationStatus status =
        [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];

    return status == AVAuthorizationStatusAuthorized;
}

- (void)startCamera {

    dispatch_async(self.cameraQueue, ^{

        if (self.running || self.captureSession) {
            return;
        }

        if (![self isCameraAuthorized]) {

            NSLog(@"[AZRA Gesture] Camera permission is not authorized.");
            return;
        }

        [self configureAndStartCamera];
    });
}

- (void)configureAndStartCamera {

    AVCaptureDevice *frontCamera =
        [AVCaptureDevice defaultDeviceWithDeviceType:
            AVCaptureDeviceTypeBuiltInWideAngleCamera
            mediaType:AVMediaTypeVideo
            position:AVCaptureDevicePositionFront];

    if (!frontCamera) {

        NSLog(@"[AZRA Gesture] Front camera not found.");
        return;
    }

    NSError *error = nil;

    AVCaptureSession *session =
        [[AVCaptureSession alloc] init];

    session.sessionPreset = AVCaptureSessionPreset640x480;

    AVCaptureDeviceInput *input =
        [AVCaptureDeviceInput deviceInputWithDevice:frontCamera
                                              error:&error];

    if (!input || error) {

        NSLog(@"[AZRA Gesture] Camera input error: %@", error);
        return;
    }

    if (![session canAddInput:input]) {

        NSLog(@"[AZRA Gesture] Cannot add camera input.");
        return;
    }

    [session addInput:input];

    AVCaptureVideoDataOutput *output =
        [[AVCaptureVideoDataOutput alloc] init];

    output.alwaysDiscardsLateVideoFrames = YES;

    output.videoSettings = @{
        (id)kCVPixelBufferPixelFormatTypeKey:
            @(kCVPixelFormatType_32BGRA)
    };

    if (![session canAddOutput:output]) {

        NSLog(@"[AZRA Gesture] Cannot add video output.");
        return;
    }

    [session addOutput:output];

    [output setSampleBufferDelegate:self
                              queue:self.cameraQueue];

    self.captureSession = session;

    [session startRunning];

    self.running = session.isRunning;

    NSLog(@"[AZRA Gesture] Camera started: %d", self.running);
}

- (void)stopCamera {

    dispatch_async(self.cameraQueue, ^{

        if (self.captureSession) {

            [self.captureSession stopRunning];

            self.captureSession = nil;
        }

        self.running = NO;
        self.lastFrameProcessingTime = 0;

        NSLog(@"[AZRA Gesture] Camera stopped.");
    });
}

- (void)captureOutput:(AVCaptureOutput *)output
 didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer
       fromConnection:(AVCaptureConnection *)connection {

    if (!self.running || !sampleBuffer) {
        return;
    }

    AZGestureEngine *engine =
        [AZGestureEngine sharedEngine];

    if (!engine.isEnabled) {
        return;
    }

    /*
     Limit Vision processing to approximately 8 FPS
     to reduce CPU and battery consumption.
    */

    CFTimeInterval now = CACurrentMediaTime();

    if (now - self.lastFrameProcessingTime < 0.125) {
        return;
    }

    self.lastFrameProcessingTime = now;

    [engine processSampleBuffer:sampleBuffer];
}

@end
