
#import "AZGestureEngine.h"
#import <Vision/Vision.h>
#import <ImageIO/ImageIO.h>
#import <math.h>

@interface AZGestureEngine ()

@property (nonatomic, strong) VNDetectHumanHandPoseRequest *handRequest;

@property (nonatomic, assign) CGPoint previousFingerPosition;
@property (nonatomic, assign) CGPoint previousPalmPosition;

@property (nonatomic, assign) CGFloat accumulatedRotation;
@property (nonatomic, assign) BOOL hasPreviousPosition;
@property (nonatomic, assign) BOOL palmWasOpen;

@property (nonatomic, assign) NSTimeInterval lastGestureTime;

@end

@implementation AZGestureEngine

+ (instancetype)sharedEngine {
    static AZGestureEngine *engine;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        engine = [[AZGestureEngine alloc] init];
    });

    return engine;
}

- (instancetype)init {
    self = [super init];

    if (self) {
        _enabled = NO;

        _handRequest = [[VNDetectHumanHandPoseRequest alloc] init];
        _handRequest.maximumHandCount = 1;

        _hasPreviousPosition = NO;
        _accumulatedRotation = 0;
        _lastGestureTime = 0;
    }

    return self;
}

- (void)startRecognition {
    self.enabled = YES;
    self.hasPreviousPosition = NO;
    self.accumulatedRotation = 0;
    self.palmWasOpen = NO;

    NSLog(@"[AZRA Gesture] Recognition started.");
}

- (void)stopRecognition {
    self.enabled = NO;
    self.hasPreviousPosition = NO;
    self.accumulatedRotation = 0;
    self.palmWasOpen = NO;

    NSLog(@"[AZRA Gesture] Recognition stopped.");
}

- (void)processSampleBuffer:(CMSampleBufferRef)sampleBuffer {

    if (!self.enabled || !sampleBuffer) {
        return;
    }

    VNImageRequestHandler *handler =
        [[VNImageRequestHandler alloc]
            initWithCMSampleBuffer:sampleBuffer
                           options:@{}];

    NSError *error = nil;

    if (![handler performRequests:@[self.handRequest]
                            error:&error]) {
        return;
    }

    NSArray<VNHumanHandPoseObservation *> *observations =
        self.handRequest.results;

    if (observations.count == 0) {
        self.hasPreviousPosition = NO;
        self.accumulatedRotation = 0;
        self.palmWasOpen = NO;
        return;
    }

    VNHumanHandPoseObservation *hand = observations.firstObject;

    VNRecognizedPoint *wrist =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameWrist
            error:nil];

    VNRecognizedPoint *indexTip =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameIndexTip
            error:nil];

    VNRecognizedPoint *indexMCP =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameIndexMCP
            error:nil];

    VNRecognizedPoint *middleMCP =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameMiddleMCP
            error:nil];

    VNRecognizedPoint *middleTip =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameMiddleTip
            error:nil];

    VNRecognizedPoint *ringTip =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameRingTip
            error:nil];

    VNRecognizedPoint *littleTip =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameLittleTip
            error:nil];

    if (!wrist || !indexTip || !indexMCP || !middleMCP ||
        !middleTip || !ringTip || !littleTip) {
        return;
    }

    if (wrist.confidence < 0.4 ||
        indexTip.confidence < 0.5) {
        return;
    }

    CGPoint finger = indexTip.location;

    CGPoint palm = CGPointMake(
        (wrist.location.x +
         indexMCP.location.x +
         middleMCP.location.x) / 3.0,

        (wrist.location.y +
         indexMCP.location.y +
         middleMCP.location.y) / 3.0
    );

    [self detectCircularGestureWithFinger:finger
                                      palm:palm];

    [self detectSwipeWithPalm:palm];

    [self detectOpenPalmWithWrist:wrist.location
                        middleTip:middleTip.location
                          ringTip:ringTip.location
                         littleTip:littleTip.location];
}

- (void)detectCircularGestureWithFinger:(CGPoint)finger
                                   palm:(CGPoint)palm {

    if (!self.hasPreviousPosition) {
        self.previousFingerPosition = finger;
        self.previousPalmPosition = palm;
        self.hasPreviousPosition = YES;
        return;
    }

    CGFloat dx = finger.x - palm.x;
    CGFloat dy = finger.y - palm.y;

    CGFloat previousDX =
        self.previousFingerPosition.x -
        self.previousPalmPosition.x;

    CGFloat previousDY =
        self.previousFingerPosition.y -
        self.previousPalmPosition.y;

    CGFloat angle = atan2(dy, dx);
    CGFloat previousAngle = atan2(previousDY, previousDX);

    CGFloat delta = angle - previousAngle;

    while (delta > M_PI) delta -= 2 * M_PI;
    while (delta < -M_PI) delta += 2 * M_PI;

    CGFloat radius = hypot(dx, dy);

    if (radius > 0.08 && radius < 0.65) {
        self.accumulatedRotation += delta;
    } else {
        self.accumulatedRotation = 0;
    }

    self.previousFingerPosition = finger;
    self.previousPalmPosition = palm;

    if (self.accumulatedRotation > 2.5) {
        [self emitGesture:AZGestureTypeVolumeUp];
        self.accumulatedRotation = 0;
    }
    else if (self.accumulatedRotation < -2.5) {
        [self emitGesture:AZGestureTypeVolumeDown];
        self.accumulatedRotation = 0;
    }
}

- (void)detectSwipeWithPalm:(CGPoint)palm {

    static CGPoint previousPalm = {0, 0};

    CGFloat movement = palm.x - previousPalm.x;

    if (fabs(movement) > 0.30) {

        if (movement > 0) {
            [self emitGesture:AZGestureTypeNextTrack];
        } else {
            [self emitGesture:AZGestureTypePreviousTrack];
        }
    }

    previousPalm = palm;
}

- (void)detectOpenPalmWithWrist:(CGPoint)wrist
                      middleTip:(CGPoint)middle
                        ringTip:(CGPoint)ring
                       littleTip:(CGPoint)little {

    CGFloat middleDistance = hypot(
        middle.x - wrist.x,
        middle.y - wrist.y
    );

    CGFloat ringDistance = hypot(
        ring.x - wrist.x,
        ring.y - wrist.y
    );

    CGFloat littleDistance = hypot(
        little.x - wrist.x,
        little.y - wrist.y
    );

    BOOL isOpen =
        middleDistance > 0.25 &&
        ringDistance > 0.22 &&
        littleDistance > 0.20;

    if (isOpen && !self.palmWasOpen) {
        [self emitGesture:AZGestureTypePlayPause];
    }

    self.palmWasOpen = isOpen;
}

- (void)emitGesture:(AZGestureType)gesture {

    NSTimeInterval now =
        [NSDate timeIntervalSinceReferenceDate];

    if (now - self.lastGestureTime < 0.8) {
        return;
    }

    self.lastGestureTime = now;

    id<AZGestureEngineDelegate> delegate = self.delegate;

    if (delegate) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [delegate gestureEngineDidRecognizeGesture:gesture];
        });
    }

    NSLog(@"[AZRA Gesture] Gesture detected: %ld",
          (long)gesture);
}

@end
