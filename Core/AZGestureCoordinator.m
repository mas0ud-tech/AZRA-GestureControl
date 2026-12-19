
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
@property (nonatomic, assign) BOOL processingActive;

@end

@implementation AZGestureCoordinator

#pragma mark - Singleton

+ (instancetype)sharedCoordinator {

    static AZGestureCoordinator *coordinator;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        coordinator = [[AZGestureCoordinator alloc] init];
    });

    return coordinator;
}

#pragma mark - Initialization

- (instancetype)init {

    self = [super init];

    if (self) {

        _active = NO;
        _playbackActive = NO;
        _processingActive = NO;

        UIApplication *application =
            [UIApplication sharedApplication];

        _deviceLocked = !application.protectedDataAvailable;
    }

    return self;
}

#pragma mark - Start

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

#pragma mark - Stop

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

#pragma mark - Playback

- (void)updatePlaybackState:(BOOL)isPlaying {

    self.playbackActive = isPlaying;

    [self updateOperatingState];
}

- (void)mediaMonitorPlaybackStateChanged:(BOOL)isPlaying {

    dispatch_async(dispatch_get_main_queue(), ^{

        [self updatePlaybackState:isPlaying];
    });
}

#pragma mark - Lock State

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
        !self.deviceLocked;

    if (shouldProcess) {
        [self startGestureProcessing];
    } else {
        [self stopGestureProcessing];
    }
}

#pragma mark - Start Processing

- (void)startGestureProcessing {

    if (self.processingActive) {
        return;
    }

    self.processingActive = YES;

    [[AZGestureEngine sharedEngine] startRecognition];

    [[AZCameraManager sharedManager] startCamera];

    NSLog(@"[AZRA Gesture] Gesture processing requested.");
}

#pragma mark - Stop Processing

- (void)stopGestureProcessing {

    self.processingActive = NO;

    [[AZGestureEngine sharedEngine] stopRecognition];

    [[AZCameraManager sharedManager] stopCamera];

    NSLog(@"[AZRA Gesture] Gesture processing stopped.");
}

#pragma mark - Gesture Commands

- (void)gestureEngineDidRecognizeGesture:(AZGestureType)gesture {

    if (!self.active ||
        !self.processingActive ||
        self.deviceLocked ||
        !self.playbackActive) {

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
