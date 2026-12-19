
#import "AZGestureCoordinator.h"

#import "AZCameraManager.h"
#import "AZMediaController.h"
#import "AZGestureEngine.h"
#import "AZMediaMonitor.h"

#import <UIKit/UIKit.h>

@interface AZGestureCoordinator ()

@property (nonatomic, assign, readwrite, getter=isActive) BOOL active;

@property (nonatomic, assign) BOOL playbackActive;
@property (nonatomic, assign) BOOL deviceLocked;
@property (nonatomic, assign) BOOL appInForeground;
@property (nonatomic, assign) BOOL processingActive;

@end

@implementation AZGestureCoordinator

#pragma mark - Initialization

+ (instancetype)sharedCoordinator {

    static AZGestureCoordinator *coordinator;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        coordinator = [[AZGestureCoordinator alloc] init];
    });

    return coordinator;
}

- (instancetype)init {

    self = [super init];

    if (self) {
        _active = NO;
        _playbackActive = NO;
        _deviceLocked = NO;
        _processingActive = NO;

        UIApplicationState state =
            [UIApplication sharedApplication].applicationState;

        _appInForeground = (state == UIApplicationStateActive);
    }

    return self;
}

#pragma mark - Start / Stop

- (void)start {

    if (self.active) {
        [self updateOperatingState];
        return;
    }

    self.active = YES;

    AZGestureEngine *engine =
        [AZGestureEngine sharedEngine];

    AZMediaMonitor *monitor =
        [AZMediaMonitor sharedMonitor];

    engine.delegate = self;
    monitor.delegate = self;

    NSNotificationCenter *center =
        [NSNotificationCenter defaultCenter];

    [center addObserver:self
               selector:@selector(applicationWillEnterBackground:)
                   name:UIApplicationDidEnterBackgroundNotification
                 object:nil];

    [center addObserver:self
               selector:@selector(applicationDidBecomeActive:)
                   name:UIApplicationDidBecomeActiveNotification
                 object:nil];

    [center addObserver:self
               selector:@selector(deviceWillLock:)
                   name:UIApplicationProtectedDataWillBecomeUnavailable
                 object:nil];

    [center addObserver:self
               selector:@selector(deviceDidUnlock:)
                   name:UIApplicationProtectedDataDidBecomeAvailable
                 object:nil];

    [monitor startMonitoring];
    [monitor refreshPlaybackState];

    NSLog(@"[AZRA Gesture] Coordinator started.");

    [self updateOperatingState];
}

- (void)stop {

    if (!self.active) {
        return;
    }

    self.active = NO;

    [[NSNotificationCenter defaultCenter]
        removeObserver:self];

    [self stopGestureProcessing];

    AZMediaMonitor *monitor =
        [AZMediaMonitor sharedMonitor];

    monitor.delegate = nil;
    [monitor stopMonitoring];

    [AZGestureEngine sharedEngine].delegate = nil;

    self.playbackActive = NO;

    NSLog(@"[AZRA Gesture] Coordinator stopped.");
}

#pragma mark - Playback State

- (void)updatePlaybackState:(BOOL)isPlaying {

    self.playbackActive = isPlaying;

    [self updateOperatingState];
}

- (void)mediaMonitorPlaybackStateChanged:(BOOL)isPlaying {

    dispatch_async(dispatch_get_main_queue(), ^{
        [self updatePlaybackState:isPlaying];
    });
}

#pragma mark - Application Lifecycle

- (void)applicationWillEnterBackground:(NSNotification *)notification {

    self.appInForeground = NO;

    NSLog(@"[AZRA Gesture] Application entered background.");

    [self updateOperatingState];
}

- (void)applicationDidBecomeActive:(NSNotification *)notification {

    self.appInForeground = YES;

    NSLog(@"[AZRA Gesture] Application became active.");

    [self updateOperatingState];
}

#pragma mark - Device Lock State

- (void)deviceWillLock:(NSNotification *)notification {

    self.deviceLocked = YES;

    NSLog(@"[AZRA Gesture] Protected data unavailable.");

    [self updateOperatingState];
}

- (void)deviceDidUnlock:(NSNotification *)notification {

    self.deviceLocked = NO;

    NSLog(@"[AZRA Gesture] Protected data available.");

    [self updateOperatingState];
}

#pragma mark - Operating State

- (void)updateOperatingState {

    if (!self.active) {
        [self stopGestureProcessing];
        return;
    }

    BOOL shouldProcess =
        self.playbackActive &&
        !self.deviceLocked &&
        self.appInForeground;

    if (shouldProcess) {
        [self startGestureProcessing];
    } else {
        [self stopGestureProcessing];
    }
}

#pragma mark - Gesture Processing

- (void)startGestureProcessing {

    if (self.processingActive) {
        return;
    }

    self.processingActive = YES;

    AZGestureEngine *engine =
        [AZGestureEngine sharedEngine];

    [engine startRecognition];

    [[AZCameraManager sharedManager] startCamera];

    NSLog(@"[AZRA Gesture] Gesture processing requested.");
}

- (void)stopGestureProcessing {

    if (!self.processingActive &&
        ![AZCameraManager sharedManager].isRunning) {
        return;
    }

    self.processingActive = NO;

    [[AZGestureEngine sharedEngine] stopRecognition];

    [[AZCameraManager sharedManager] stopCamera];

    NSLog(@"[AZRA Gesture] Gesture processing stopped.");
}

#pragma mark - Gesture Commands

- (void)gestureEngineDidRecognizeGesture:(AZGestureType)gesture {

    if (!self.active || !self.processingActive) {
        return;
    }

    AZMediaController *controller =
        [AZMediaController sharedController];

    switch (gesture) {

        case AZGestureTypeVolumeUp:
            [controller volumeUp];
            break;

        case AZGestureTypeVolumeDown:
            [controller volumeDown];
            break;

        case AZGestureTypeNextTrack:
            [controller nextTrack];
            break;

        case AZGestureTypePreviousTrack:
            [controller previousTrack];
            break;

        case AZGestureTypePlayPause:
            [controller togglePlayPause];
            break;

        case AZGestureTypeNone:
        default:
            break;
    }
}

#pragma mark - Cleanup

- (void)dealloc {

    [[NSNotificationCenter defaultCenter]
        removeObserver:self];

    [self stopGestureProcessing];
}

@end
