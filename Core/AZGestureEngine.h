
#import <Foundation/Foundation.h>
#import <CoreMedia/CoreMedia.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, AZGestureType) {
    AZGestureTypeNone = 0,
    AZGestureTypeVolumeUp,
    AZGestureTypeVolumeDown,
    AZGestureTypeNextTrack,
    AZGestureTypePreviousTrack,
    AZGestureTypePlayPause
};

@protocol AZGestureEngineDelegate <NSObject>

- (void)gestureEngineDidRecognizeGesture:(AZGestureType)gesture;

@end

@interface AZGestureEngine : NSObject

@property (nonatomic, weak, nullable) id<AZGestureEngineDelegate> delegate;

@property (nonatomic, assign, getter=isEnabled) BOOL enabled;

+ (instancetype)sharedEngine;

/// Start gesture recognition.
- (void)startRecognition;

/// Stop gesture recognition and reset tracking.
- (void)stopRecognition;

/// Process a camera frame.
- (void)processSampleBuffer:(CMSampleBufferRef)sampleBuffer;

@end

NS_ASSUME_NONNULL_END
