
#import "AZMediaController.h"

#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>
#import <Foundation/Foundation.h>
#import <dlfcn.h>

typedef NS_ENUM(unsigned int, AZMediaRemoteCommand) {
    AZMediaRemoteCommandPlay = 0,
    AZMediaRemoteCommandPause = 1,
    AZMediaRemoteCommandTogglePlayPause = 2,
    AZMediaRemoteCommandStop = 3,
    AZMediaRemoteCommandNextTrack = 4,
    AZMediaRemoteCommandPreviousTrack = 5
};

typedef Boolean (*AZMediaRemoteSendCommandFunction)(
    AZMediaRemoteCommand command,
    id userInfo
);

@interface AZMediaController ()

@property (nonatomic, assign) void *mediaRemoteHandle;

@property (nonatomic, assign)
    AZMediaRemoteSendCommandFunction sendCommandFunction;

@property (nonatomic, strong) MPVolumeView *volumeView;
@property (nonatomic, weak) UISlider *volumeSlider;

@end

@implementation AZMediaController

#pragma mark - Singleton

+ (instancetype)sharedController {

    static AZMediaController *controller;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        controller = [[AZMediaController alloc] init];
    });

    return controller;
}

#pragma mark - Initialization

- (instancetype)init {

    self = [super init];

    if (self) {
        [self loadMediaRemote];
    }

    return self;
}

- (void)dealloc {

    if (self.mediaRemoteHandle) {
        dlclose(self.mediaRemoteHandle);
        self.mediaRemoteHandle = NULL;
    }
}

#pragma mark - MediaRemote

- (void)loadMediaRemote {

    NSString *frameworkPath =
        @"/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote";

    self.mediaRemoteHandle =
        dlopen(frameworkPath.UTF8String, RTLD_NOW);

    if (!self.mediaRemoteHandle) {

        NSLog(@"[AZRA Gesture] Cannot load MediaRemote: %s",
              dlerror());

        return;
    }

    self.sendCommandFunction =
        (AZMediaRemoteSendCommandFunction)
        dlsym(self.mediaRemoteHandle,
              "MRMediaRemoteSendCommand");

    if (!self.sendCommandFunction) {
        NSLog(@"[AZRA Gesture] MRMediaRemoteSendCommand unavailable.");
    }
}

- (BOOL)sendMediaCommand:(AZMediaRemoteCommand)command {

    if (!self.sendCommandFunction) {
        NSLog(@"[AZRA Gesture] Media command unavailable.");
        return NO;
    }

    Boolean result =
        self.sendCommandFunction(command, nil);

    NSLog(@"[AZRA Gesture] Media command %u result: %d",
          command, result);

    return result;
}

#pragma mark - Playback Commands

- (void)togglePlayPause {

    [self sendMediaCommand:
        AZMediaRemoteCommandTogglePlayPause];
}

- (void)nextTrack {

    [self sendMediaCommand:
        AZMediaRemoteCommandNextTrack];
}

- (void)previousTrack {

    [self sendMediaCommand:
        AZMediaRemoteCommandPreviousTrack];
}

#pragma mark - Volume View

- (void)prepareVolumeView {

    if (self.volumeSlider && self.volumeSlider.window) {
        return;
    }

    UIWindow *targetWindow = nil;

    for (UIWindow *window in
         [UIApplication sharedApplication].windows) {

        if (window.isKeyWindow) {
            targetWindow = window;
            break;
        }
    }

    if (!targetWindow) {
        NSLog(@"[AZRA Gesture] No active window for volume control.");
        return;
    }

    if (!self.volumeView) {

        self.volumeView =
            [[MPVolumeView alloc] initWithFrame:
                CGRectMake(-100, -100, 1, 1)];

        self.volumeView.hidden = NO;
        self.volumeView.alpha = 0.01;
        self.volumeView.userInteractionEnabled = NO;
    }

    if (self.volumeView.superview != targetWindow) {

        [self.volumeView removeFromSuperview];

        [targetWindow addSubview:self.volumeView];
    }

    UISlider *slider = nil;

    for (UIView *view in self.volumeView.subviews) {

        if ([view isKindOfClass:[UISlider class]]) {
            slider = (UISlider *)view;
            break;
        }
    }

    if (!slider) {
        NSLog(@"[AZRA Gesture] Volume slider not found.");
        return;
    }

    self.volumeSlider = slider;
}

#pragma mark - Volume Control

- (void)volumeUp {

    [self adjustVolumeBy:0.06f];
}

- (void)volumeDown {

    [self adjustVolumeBy:-0.06f];
}

- (void)setVolume:(float)volume {

    float normalizedVolume =
        MAX(0.0f, MIN(1.0f, volume));

    dispatch_async(dispatch_get_main_queue(), ^{

        [self prepareVolumeView];

        UISlider *slider = self.volumeSlider;

        if (!slider) {
            return;
        }

        [slider setValue:normalizedVolume animated:NO];

        [slider sendActionsForControlEvents:
            UIControlEventValueChanged];

        NSLog(@"[AZRA Gesture] Volume set: %.2f",
              normalizedVolume);
    });
}

- (void)adjustVolumeBy:(float)change {

    dispatch_async(dispatch_get_main_queue(), ^{

        [self prepareVolumeView];

        UISlider *slider = self.volumeSlider;

        if (!slider) {
            return;
        }

        float currentVolume = slider.value;

        float newVolume =
            MAX(0.0f, MIN(1.0f, currentVolume + change));

        [slider setValue:newVolume animated:NO];

        [slider sendActionsForControlEvents:
            UIControlEventValueChanged];

        NSLog(@"[AZRA Gesture] Volume changed: %.2f",
              newVolume);
    });
}

@end
