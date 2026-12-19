
#import "AZGestureEngine.h"

#import <Vision/Vision.h>
#import <CoreMedia/CoreMedia.h>
#import <math.h>

static const CGFloat AZRA_MIN_CONFIDENCE = 0.40f;
static const CGFloat AZRA_MIN_RADIUS = 0.08f;
static const CGFloat AZRA_MAX_RADIUS = 0.65f;
static const CGFloat AZRA_CIRCLE_THRESHOLD = 2.0f * M_PI;
static const CGFloat AZRA_SWIPE_THRESHOLD = 0.28f;

static const NSTimeInterval AZRA_GESTURE_COOLDOWN = 0.65;
static const NSTimeInterval AZRA_SWIPE_MAX_DURATION = 0.85;

@interface AZGestureEngine ()

@property (nonatomic, strong) VNDetectHumanHandPoseRequest *handRequest;

@property (nonatomic, assign) CGPoint previousFingerPosition;
@property (nonatomic, assign) CGPoint previousPalmPosition;
@property (nonatomic, assign) BOOL hasPreviousPosition;

@property (nonatomic, assign) CGFloat accumulatedRotation;

@property (nonatomic, assign) CGPoint swipeStartPosition;
@property (nonatomic, assign) NSTimeInterval swipeStartTime;
@property (nonatomic, assign) BOOL hasSwipeStart;

@property (nonatomic, assign) BOOL palmWasOpen;
@property (nonatomic, assign) NSTimeInterval lastGestureTime;

@end

@implementation AZGestureEngine

#pragma mark - Singleton

+ (instancetype)sharedEngine {

    static AZGestureEngine *engine;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        engine = [[AZGestureEngine alloc] init];
    });

    return engine;
}

#pragma mark - Initialization

- (instancetype)init {

    self = [super init];

    if (self) {

        _enabled = NO;

        _handRequest =
            [[VNDetectHumanHandPoseRequest alloc] init];

        _handRequest.maximumHandCount = 1;

        [self resetTrackingState];
    }

    return self;
}

#pragma mark - Recognition

- (void)startRecognition {

    if (self.enabled) {
        return;
    }

    self.enabled = YES;

    [self resetTrackingState];

    NSLog(@"[AZRA Gesture] Recognition started.");
}

- (void)stopRecognition {

    self.enabled = NO;

    [self resetTrackingState];

    NSLog(@"[AZRA Gesture] Recognition stopped.");
}

- (void)resetTrackingState {

    self.previousFingerPosition = CGPointZero;
    self.previousPalmPosition = CGPointZero;
    self.hasPreviousPosition = NO;

    self.accumulatedRotation = 0;

    self.swipeStartPosition = CGPointZero;
    self.swipeStartTime = 0;
    self.hasSwipeStart = NO;

    self.palmWasOpen = NO;
    self.lastGestureTime = 0;
}

#pragma mark - Frame Processing

- (void)processSampleBuffer:(CMSampleBufferRef)sampleBuffer {

    if (!self.enabled || !sampleBuffer) {
        return;
    }

    CVPixelBufferRef pixelBuffer =
        CMSampleBufferGetImageBuffer(sampleBuffer);

    if (!pixelBuffer) {
        return;
    }

    VNImageRequestHandler *handler =
        [[VNImageRequestHandler alloc]
            initWithCVPixelBuffer:pixelBuffer
                          options:@{}];

    NSError *error = nil;

    BOOL success =
        [handler performRequests:@[self.handRequest]
                           error:&error];

    if (!success || error) {

        NSLog(@"[AZRA Gesture] Vision error: %@", error);

        [self resetTrackingState];

        return;
    }

    NSArray<VNHumanHandPoseObservation *> *results =
        self.handRequest.results;

    if (results.count == 0) {

        [self resetTrackingState];

        return;
    }

    [self analyzeHand:results.firstObject];
}

#pragma mark - Hand Analysis

- (void)analyzeHand:(VNHumanHandPoseObservation *)hand {

    NSError *error = nil;

    VNRecognizedPoint *wrist =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameWrist
                                    error:&error];

    VNRecognizedPoint *indexTip =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameIndexTip
                                    error:&error];

    VNRecognizedPoint *middleMCP =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameMiddleMCP
                                    error:&error];

    VNRecognizedPoint *middleTip =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameMiddleTip
                                    error:&error];

    VNRecognizedPoint *ringTip =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameRingTip
                                    error:&error];

    VNRecognizedPoint *littleTip =
        [hand recognizedPointForJointName:
            VNHumanHandPoseObservationJointNameLittleTip
                                    error:&error];

    if (!wrist || !indexTip || !middleMCP ||
        !middleTip || !ringTip || !littleTip) {

        [self resetTrackingState];
        return;
    }

    if (wrist.confidence < AZRA_MIN_CONFIDENCE ||
        indexTip.confidence < AZRA_MIN_CONFIDENCE ||
        middleMCP.confidence < AZRA_MIN_CONFIDENCE ||
        middleTip.confidence < AZRA_MIN_CONFIDENCE ||
        ringTip.confidence < AZRA_MIN_CONFIDENCE ||
        littleTip.confidence < AZRA_MIN_CONFIDENCE) {

        [self resetTrackingState];
        return;
    }

    CGPoint wristPosition = wrist.location;
    CGPoint fingerPosition = indexTip.location;

    CGPoint palmPosition = CGPointMake(
        (wrist.location.x + middleMCP.location.x) / 2.0,
        (wrist.location.y + middleMCP.location.y) / 2.0
    );

    BOOL openPalm =
        [self isOpenPalmWithWrist:wristPosition
                       middleTip:middleTip.location
                         ringTip:ringTip.location
                        littleTip:littleTip.location];

    if (openPalm && !self.palmWasOpen) {
        [self emitGesture:AZGestureTypePlayPause];
    }

    self.palmWasOpen = openPalm;

    if (!self.hasPreviousPosition) {

        self.previousFingerPosition = fingerPosition;
        self.previousPalmPosition = palmPosition;

        self.hasPreviousPosition = YES;

        [self resetSwipeTrackingAtPosition:palmPosition];

        return;
    }

    // Open palm is reserved for Play/Pause.
    // Do not interpret its movement as another gesture.
    if (openPalm) {

        self.previousFingerPosition = fingerPosition;
        self.previousPalmPosition = palmPosition;

        [self resetSwipeTrackingAtPosition:palmPosition];

        self.accumulatedRotation = 0;

        return;
    }

    BOOL circularGesture =
        [self detectCircularGestureWithFinger:fingerPosition
                                         palm:palmPosition];

    if (!circularGesture) {
        [self detectSwipeWithPalm:palmPosition];
    } else {
        [self resetSwipeTrackingAtPosition:palmPosition];
    }

    self.previousFingerPosition = fingerPosition;
    self.previousPalmPosition = palmPosition;
}

#pragma mark - Open Palm

- (BOOL)isOpenPalmWithWrist:(CGPoint)wrist
                 middleTip:(CGPoint)middle
                   ringTip:(CGPoint)ring
                  littleTip:(CGPoint)little {

    CGFloat middleDistance =
        [self distanceBetween:wrist and:middle];

    CGFloat ringDistance =
        [self distanceBetween:wrist and:ring];

    CGFloat littleDistance =
        [self distanceBetween:wrist and:little];

    return (
        middleDistance > 0.30 &&
        ringDistance > 0.25 &&
        littleDistance > 0.22
    );
}

#pragma mark - Circular Gesture

- (BOOL)detectCircularGestureWithFinger:(CGPoint)finger
                                   palm:(CGPoint)palm {

    CGFloat dx = finger.x - palm.x;
    CGFloat dy = finger.y - palm.y;

    CGFloat radius = sqrt(dx * dx + dy * dy);

    if (radius < AZRA_MIN_RADIUS ||
        radius > AZRA_MAX_RADIUS) {

        self.accumulatedRotation = 0;

        return NO;
    }

    CGFloat previousDX =
        self.previousFingerPosition.x -
        self.previousPalmPosition.x;

    CGFloat previousDY =
        self.previousFingerPosition.y -
        self.previousPalmPosition.y;

    CGFloat previousRadius =
        sqrt(previousDX * previousDX +
             previousDY * previousDY);

    if (previousRadius < AZRA_MIN_RADIUS ||
        previousRadius > AZRA_MAX_RADIUS) {

        self.accumulatedRotation = 0;

        return NO;
    }

    CGFloat previousAngle =
        atan2(previousDY, previousDX);

    CGFloat currentAngle =
        atan2(dy, dx);

    CGFloat delta =
        currentAngle - previousAngle;

    while (delta > M_PI) {
        delta -= 2.0 * M_PI;
    }

    while (delta < -M_PI) {
        delta += 2.0 * M_PI;
    }

    self.accumulatedRotation += delta;

    if (self.accumulatedRotation >= AZRA_CIRCLE_THRESHOLD) {

        self.accumulatedRotation = 0;

        [self emitGesture:AZGestureTypeVolumeUp];

        return YES;
    }

    if (self.accumulatedRotation <= -AZRA_CIRCLE_THRESHOLD) {

        self.accumulatedRotation = 0;

        [self emitGesture:AZGestureTypeVolumeDown];

        return YES;
    }

    return NO;
}

#pragma mark - Swipe

- (void)resetSwipeTrackingAtPosition:(CGPoint)position {

    self.swipeStartPosition = position;

    self.swipeStartTime =
        [NSDate timeIntervalSinceReferenceDate];

    self.hasSwipeStart = YES;
}

- (void)detectSwipeWithPalm:(CGPoint)palm {

    NSTimeInterval now =
        [NSDate timeIntervalSinceReferenceDate];

    if (!self.hasSwipeStart) {

        [self resetSwipeTrackingAtPosition:palm];

        return;
    }

    NSTimeInterval duration =
        now - self.swipeStartTime;

    if (duration > AZRA_SWIPE_MAX_DURATION) {

        [self resetSwipeTrackingAtPosition:palm];

        return;
    }

    CGFloat movement =
        palm.x - self.swipeStartPosition.x;

    if (fabs(movement) < AZRA_SWIPE_THRESHOLD) {
        return;
    }

    if (movement > 0) {

        [self emitGesture:AZGestureTypeNextTrack];

    } else {

        [self emitGesture:AZGestureTypePreviousTrack];
    }

    [self resetSwipeTrackingAtPosition:palm];
}

#pragma mark - Dispatch

- (void)emitGesture:(AZGestureType)gesture {

    if (!self.enabled ||
        gesture == AZGestureTypeNone) {

        return;
    }

    NSTimeInterval now =
        [NSDate timeIntervalSinceReferenceDate];

    if (now - self.lastGestureTime <
        AZRA_GESTURE_COOLDOWN) {

        return;
    }

    self.lastGestureTime = now;

    NSLog(@"[AZRA Gesture] Recognized gesture: %ld",
          (long)gesture);

    id<AZGestureEngineDelegate> delegate = self.delegate;

    if (delegate &&
        [delegate respondsToSelector:
            @selector(gestureEngineDidRecognizeGesture:)]) {

        dispatch_async(dispatch_get_main_queue(), ^{

            [delegate gestureEngineDidRecognizeGesture:gesture];
        });
    }
}

#pragma mark - Geometry

- (CGFloat)distanceBetween:(CGPoint)first
                       and:(CGPoint)second {

    CGFloat dx = first.x - second.x;
    CGFloat dy = first.y - second.y;

    return sqrt(dx * dx + dy * dy);
}

@end
