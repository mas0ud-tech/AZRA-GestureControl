#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@protocol AZMediaMonitorDelegate <NSObject>

/// Called when system media playback state changes.
- (void)mediaMonitorPlaybackStateChanged:(BOOL)isPlaying;

@end

@interface AZMediaMonitor : NSObject

@property (nonatomic, weak, nullable) id<AZMediaMonitorDelegate> delegate;

/// Current system playback state.
@property (nonatomic, assign, readonly, getter=isPlaying) BOOL playing;

/// Start monitoring system media playback.
- (void)startMonitoring;

/// Stop monitoring system media playback.
- (void)stopMonitoring;

/// Request the latest playback state.
- (void)refreshPlaybackState;

+ (instancetype)sharedMonitor;

@end

NS_ASSUME_NONNULL_END
