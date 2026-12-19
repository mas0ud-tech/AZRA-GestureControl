
#import "AZCameraManager.h"
#import <AVFoundation/AVFoundation.h>

@interface AZCameraManager () <AVCaptureVideoDataOutputSampleBufferDelegate>

@property (nonatomic, readwrite, getter=isRunning) BOOL running;
@property (nonatomic, strong) AVCaptureSession *captureSession;
@property (nonatomic, strong) dispatch_queue_t cameraQueue;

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

        if (self.running) {
            return;
        }

        AVAuthorizationStatus status =
            [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];

        if (status == AVAuthorizationStatusDenied ||
            status == AVAuthorizationStatusRestricted) {
            NSLog(@"[AZRA Gesture] Camera access unavailable.");
            return;
        }

        if (status == AVAuthorizationStatusNotDetermined) {

            [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo
                                     completionHandler:^(BOOL granted) {

                if (granted) {
                    dispatch_async(self.cameraQueue, ^{
                        [self configureAndStartCamera];
                    });
                } else {
                    NSLog(@"[AZRA Gesture] Camera permission denied.");
                }
            }];

            return;
        }

        [self configureAndStartCamera];
    });
}

- (void)configureAndStartCamera {

    if (self.running) {
        return;
    }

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

    AVCaptureSession *session = [[AVCaptureSession alloc] init];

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

        NSLog(@"[AZRA Gesture] Camera stopped.");
    });
}

- (void)captureOutput:(AVCaptureOutput *)output
 didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer
       fromConnection:(AVCaptureConnection *)connection {

    // Video frames will be processed by AZRA Gesture Engine.
}

@end
