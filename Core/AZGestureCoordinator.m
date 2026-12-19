#import "AZGestureCoordinator.h"
#import "AZCameraManager.h"
#import "AZMediaController.h"
#import <UIKit/UIKit.h>

@interface AZGestureCoordinator ()

@property (nonatomic, assign, readwrite, getter=isActive) BOOL active;
@property (nonatomic, assign) BOOL playbackActive;
@property (nonatomic, assign) BOOL deviceLocked;

@end

@implementation AZGestureCoordinator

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
    }

    return self;
}

- (void)start {
    dispatch_async(dispatch_get_main_queue(), ^{

        if (self.active) {
            return;
        }

        self.active = YES;

        [AZGestureEngine sharedEngine].delegate = self;
        [AZMediaMonitor sharedMonitor].delegate = self;

        [[AZMediaMonitor sharedMonitor] startMonitoring];

        NSNotificationCenter *center =
            [NSNotificationCenter defaultCenter];

        [center addObserver:self
                   selector:@selector(deviceWillLock)
                       name:UIApplicationProtectedDataWillBecomeUnavailable
                     object:nil];

        [center addObserver:self
                   selector:@selector(deviceDidUnlock)
                       name:UIApplicationProtectedDataDidBecomeAvailable
                     object:nil];

        [center addObserver:self
                   selector:@selector(applicationDidEnterBackground)
                       name:UIApplicationDidEnterBackgroundNotification
                     object:nil];

        [[AZMediaMonitor sharedMonitor] refreshPlaybackState];

        NSLog(@"[AZRA Gesture] Coordinator started.");
    });
}

- (void)stop {
    dispatch_async(dispatch_get_main_queue(), ^{

        if (!self.active) {
            return;
        }

        self.active = NO;

        [[NSNotificationCenter defaultCenter] removeObserver:self];

        [[AZMediaMonitor sharedMonitor] stopMonitoring];

        [self stopGestureProcessing];

        NSLog(@"[AZRA Gesture] Coordinator stopped.");
    });
}

- (void)updatePlaybackState:(BOOL)isPlaying {
    dispatch_async(dispatch_get_main_queue(), ^{

        self.playbackActive = isPlaying;

        [self updateOperatingState];
    });
}

- (void)mediaMonitorPlaybackStateChanged:(BOOL)isPlaying {
    [self updatePlaybackState:isPlaying];
}

- (void)updateOperatingState {

    BOOL shouldRun =
        self.active &&
        self.playbackActive &&
        !self.deviceLocked;

    if (shouldRun) {

        AZCameraManager *camera =
            [AZCameraManager sharedManager];

        if (!camera.isRunning) {
            [camera startCamera];
        }

        [[AZGestureEngine sharedEngine] startRecognition];

    } else {

        [self stopGestureProcessing];
    }
}

- (void)stopGestureProcessing {

    [[AZGestureEngine sharedEngine] stopRecognition];

    [[AZCameraManager sharedManager] stopCamera];
}

- (void)deviceWillLock {
    dispatch_async(dispatch_get_main_queue(), ^{

        self.deviceLocked = YES;

        [self stopGestureProcessing];

        NSLog(@"[AZRA Gesture] Device locked. Camera stopped.");
    });
}

- (void)deviceDidUnlock {
    dispatch_async(dispatch_get_main_queue(), ^{

        self.deviceLocked = NO;

        [self updateOperatingState];

        NSLog(@"[AZRA Gesture] Device unlocked.");
    });
}

- (void)applicationDidEnterBackground {
    dispatch_async(dispatch_get_main_queue(), ^{

        [self stopGestureProcessing];

        NSLog(@"[AZRA Gesture] Background detected. Camera stopped.");
    });
}

- (void)gestureEngineDidRecognizeGesture:(AZGestureType)gesture {

    if (!self.active ||
        !self.playbackActive ||
        self.deviceLocked) {
        return;
    }

    AZMediaController *media =
        [AZMediaController sharedController];

    switch (gesture) {

        case AZGestureTypeVolumeUp:
            [media volumeUp];
            break;

        case AZGestureTypeVolumeDown:
            [media volumeDown];
            break;

        case AZGestureTypeNextTrack:
            [media nextTrack];
            break;

        case AZGestureTypePreviousTrack:
            [media previousTrack];
            break;

        case AZGestureTypePlayPause:
            [media togglePlayPause];
            break;

        case AZGestureTypeNone:
        default:
            break;
    }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
