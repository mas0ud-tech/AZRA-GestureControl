
#import "AZGestureEngine.h"

#import <Vision/Vision.h>
#import <CoreMedia/CoreMedia.h>
#import <UIKit/UIKit.h>
#import <math.h>

static const CGFloat AZRA_MIN_POINT_CONFIDENCE = 0.40f;
static const CGFloat AZRA_MIN_CIRCLE_RADIUS = 0.08f;
static const CGFloat AZRA_MAX_CIRCLE_RADIUS = 0.65f;
static const CGFloat AZRA_CIRCLE_TRIGGER_ANGLE = 2.0f * M_PI;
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
@property (nonatomic, assign) BOOL hasSwipeStart;
@property (nonatomic, assign) NSTimeInterval swipeStartTime;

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

        [self resetTrackingState];
    }

    return self;
}

#pragma mark - Recognition Control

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
    self.hasSwipeStart = NO;
    self.swipeStartTime = 0;

    self.palmWasOpen = NO;
    self.lastGestureTime = 0;
}

#pragma mark - Sample Processing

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

    NSArray<VNHumanHandPoseObservation *> *observations =
        self.handRequest.results;

    if (observations.count == 0) {
        [self resetTrackingState];
        return;
    }

    VNHumanHandPoseObservation *hand = observations.firstObject;

    [self analyzeHand:hand];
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

    if (wrist.confidence < AZRA_MIN_POINT_CONFIDENCE ||
        indexTip.confidence < AZRA_MIN_POINT_CONFIDENCE ||
        middleMCP.confidence < AZRA_MIN_POINT_CONFIDENCE ||
        middleTip.confidence < AZRA_MIN_POINT_CONFIDENCE ||
        ringTip.confidence < AZRA_MIN_POINT_CONFIDENCE ||
        littleTip.confidence < AZRA_MIN_POINT_CONFIDENCE) {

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

    // Open palm: Play / Pause.
    if (openPalm && !self.palmWasOpen) {
        [self emitGesture:AZGestureTypePlayPause];
    }

    self.palmWasOpen = openPalm;

    if (!self.hasPreviousPosition) {
        self.previousFingerPosition = fingerPosition;
        self.previousPalmPosition = palmPosition;
        self.hasPreviousPosition = YES;

        self.swipeStartPosition = palmPosition;
        self.swipeStartTime = [NSDate timeIntervalSinceReferenceDate];
        self.hasSwipeStart = YES;

        return;
    }

    [self detectCircularGestureWithFinger:fingerPosition
                                    palm:palmPosition];

    [self detectSwipeWithPalm:palmPosition];

    self.previousFingerPosition = fingerPosition;
    self.previousPalmPosition = palmPosition;
}

#pragma mark - Open Palm Detection

- (BOOL)isOpenPalmWithWrist:(CGPoint)wrist
                  middleTip:(CGPoint)middle
                    ringTip:(CGPoint)ring
                   littleTip:(CGPoint)little {

    CGFloat middleDistance = [self distanceBetween:wrist and:middle];
    CGFloat ringDistance = [self distanceBetween:wrist and:ring];
    CGFloat littleDistance = [self distanceBetween:wrist and:little];

    return (
        middleDistance > 0.30 &&
        ringDistance > 0.25 &&
        littleDistance > 0.22
    );
}

#pragma mark - Circular Gesture Detection

- (void)detectCircularGestureWithFinger:(CGPoint)finger
                                  palm:(CGPoint)palm {

    CGFloat deltaX = finger.x - palm.x;
    CGFloat deltaY = finger.y - palm.y;

    CGFloat radius = sqrt(deltaX * deltaX + deltaY * deltaY);

    if (radius < AZRA_MIN_CIRCLE_RADIUS ||
        radius > AZRA_MAX_CIRCLE_RADIUS) {

        self.accumulatedRotation = 0;
        return;
    }

    CGFloat previousDeltaX =
        self.previousFingerPosition.x - self.previousPalmPosition.x;

    CGFloat previousDeltaY =
        self.previousFingerPosition.y - self.previousPalmPosition.y;

    CGFloat previousRadius =
        sqrt(previousDeltaX * previousDeltaX +
             previousDeltaY * previousDeltaY);

    if (previousRadius < AZRA_MIN_CIRCLE_RADIUS ||
        previousRadius > AZRA_MAX_CIRCLE_RADIUS) {

        self.accumulatedRotation = 0;
        return;
    }

    CGFloat previousAngle = atan2(previousDeltaY, previousDeltaX);
    CGFloat currentAngle = atan2(deltaY, deltaX);

    CGFloat angleDifference = currentAngle - previousAngle;

    while (angleDifference > M_PI) {
        angleDifference -= 2.0 * M_PI;
    }

    while (angleDifference < -M_PI) {
        angleDifference += 2.0 * M_PI;
    }

    self.accumulatedRotation += angleDifference;

    if (self.accumulatedRotation >= AZRA_CIRCLE_TRIGGER_ANGLE) {

        self.accumulatedRotation = 0;
        [self emitGesture:AZGestureTypeVolumeUp];

    } else if (self.accumulatedRotation <= -AZRA_CIRCLE_TRIGGER_ANGLE) {

        self.accumulatedRotation = 0;
        [self emitGesture:AZGestureTypeVolumeDown];
    }
}

#pragma mark - Swipe Detection

- (void)detectSwipeWithPalm:(CGPoint)palm) {

    NSTimeInterval now =
        [NSDate timeIntervalSinceReferenceDate];

    if (!self.hasSwipeStart) {
        self.swipeStartPosition = palm;
        self.swipeStartTime = now;
        self.hasSwipeStart = YES;
        return;
    }

    NSTimeInterval duration = now - self.swipeStartTime;

    if (duration > AZRA_SWIPE_MAX_DURATION) {
        self.swipeStartPosition = palm;
        self.swipeStartTime = now;
        return;
    }

    CGFloat horizontalMovement =
        palm.x - self.swipeStartPosition.x;

    if (fabs(horizontalMovement) < AZRA_SWIPE_THRESHOLD) {
        return;
    }

    if (horizontalMovement > 0) {
        [self emitGesture:AZGestureTypeNextTrack];
    } else {
        [self emitGesture:AZGestureTypePreviousTrack];
    }

    self.swipeStartPosition = palm;
    self.swipeStartTime = now;
}

#pragma mark - Gesture Dispatch

- (void)emitGesture:(AZGestureType)gesture {

    if (!self.enabled || gesture == AZGestureTypeNone) {
        return;
    }

    NSTimeInterval now =
        [NSDate timeIntervalSinceReferenceDate];

    if (now - self.lastGestureTime < AZRA_GESTURE_COOLDOWN) {
        return;
    }

    self.lastGestureTime = now;

    NSLog(@"[AZRA Gesture] Gesture recognized: %ld",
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
