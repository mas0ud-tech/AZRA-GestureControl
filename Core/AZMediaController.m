#import "AZMediaController.h"
#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>
#import <objc/message.h>
#import <dlfcn.h>

@implementation AZMediaController

+ (instancetype)sharedController {
    static AZMediaController *controller;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        controller = [[AZMediaController alloc] init];
    });

    return controller;
}

- (void)sendMediaCommand:(unsigned int)command {

    /*
     Send system media commands through MediaRemote.
     This API is private and must be tested on-device.
    */

    void *handle = dlopen(
        "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote",
        RTLD_LAZY
    );

    if (!handle) {
        NSLog(@"[AZRA Gesture] MediaRemote unavailable.");
        return;
    }

    typedef void (*MRCommandFunction)(unsigned int);

    MRCommandFunction sendCommand =
        (MRCommandFunction)dlsym(
            handle,
            "MRMediaRemoteSendCommand"
        );

    if (!sendCommand) {
        NSLog(@"[AZRA Gesture] Media command symbol unavailable.");
        dlclose(handle);
        return;
    }

    sendCommand(command);

    dlclose(handle);
}

- (void)togglePlayPause {
    [self sendMediaCommand:2];
}

- (void)nextTrack {
    [self sendMediaCommand:4];
}

- (void)previousTrack {
    [self sendMediaCommand:5];
}

- (void)volumeUp {
    dispatch_async(dispatch_get_main_queue(), ^{
        MPVolumeView *volumeView = [[MPVolumeView alloc] init];

        UISlider *slider = nil;

        for (UIView *view in volumeView.subviews) {
            if ([view isKindOfClass:[UISlider class]]) {
                slider = (UISlider *)view;
                break;
            }
        }

        if (!slider) {
            NSLog(@"[AZRA Gesture] Volume slider unavailable.");
            return;
        }

        float nextValue = MIN(slider.value + 0.06f, 1.0f);
        [slider setValue:nextValue animated:NO];

        [slider sendActionsForControlEvents:UIControlEventTouchUpInside];
    });
}

- (void)volumeDown {
    dispatch_async(dispatch_get_main_queue(), ^{
        MPVolumeView *volumeView = [[MPVolumeView alloc] init];

        UISlider *slider = nil;

        for (UIView *view in volumeView.subviews) {
            if ([view isKindOfClass:[UISlider class]]) {
                slider = (UISlider *)view;
                break;
            }
        }

        if (!slider) {
            NSLog(@"[AZRA Gesture] Volume slider unavailable.");
            return;
        }

        float nextValue = MAX(slider.value - 0.06f, 0.0f);
        [slider setValue:nextValue animated:NO];

        [slider sendActionsForControlEvents:UIControlEventTouchUpInside];
    });
}

- (void)setVolume:(float)volume {
    float safeVolume = MAX(0.0f, MIN(volume, 1.0f));

    dispatch_async(dispatch_get_main_queue(), ^{
        MPVolumeView *volumeView = [[MPVolumeView alloc] init];

        UISlider *slider = nil;

        for (UIView *view in volumeView.subviews) {
            if ([view isKindOfClass:[UISlider class]]) {
                slider = (UISlider *)view;
                break;
            }
        }

        if (!slider) {
            NSLog(@"[AZRA Gesture] Volume slider unavailable.");
            return;
        }

        [slider setValue:safeVolume animated:NO];
        [slider sendActionsForControlEvents:UIControlEventTouchUpInside];
    });
}

@end
