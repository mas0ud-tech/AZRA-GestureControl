#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface AZMediaController : NSObject

+ (instancetype)sharedController;

/// Toggle system media playback.
- (void)togglePlayPause;

/// Skip to the next track.
- (void)nextTrack;

/// Return to the previous track.
- (void)previousTrack;

/// Increase system media volume.
- (void)volumeUp;

/// Decrease system media volume.
- (void)volumeDown;

/// Set volume using a normalized value between 0.0 and 1.0.
- (void)setVolume:(float)volume;

@end

NS_ASSUME_NONNULL_END
