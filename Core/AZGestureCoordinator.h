#import <Foundation/Foundation.h>
#import "AZGestureEngine.h"
#import "AZMediaMonitor.h"

NS_ASSUME_NONNULL_BEGIN

@interface AZGestureCoordinator : NSObject
    <AZGestureEngineDelegate, AZMediaMonitorDelegate>

@property (nonatomic, assign, readonly, getter=isActive) BOOL active;

/// Shared coordinator instance.
+ (instancetype)sharedCoordinator;

/// Enable gesture control.
- (void)start;

/// Disable gesture control and stop camera processing.
- (void)stop;

/// Update the coordinator according to the system playback state.
- (void)updatePlaybackState:(BOOL)isPlaying;

@end

NS_ASSUME_NONNULL_END
