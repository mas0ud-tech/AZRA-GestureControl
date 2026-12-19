
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

#import "Core/AZGestureCoordinator.h"

static NSString *const AZRAPreferencePath =
    @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist";

static BOOL AZRAGestureEnabled = NO;

static void AZRALoadPreferences(void) {

    NSDictionary *preferences =
        [NSDictionary dictionaryWithContentsOfFile:AZRAPreferencePath];

    id enabledValue = preferences[@"Enabled"];

    AZRAGestureEnabled =
        [enabledValue respondsToSelector:@selector(boolValue)]
        ? [enabledValue boolValue]
        : NO;
}

static void AZRASynchronizeCoordinator(void) {

    AZGestureCoordinator *coordinator =
        [AZGestureCoordinator sharedCoordinator];

    if (AZRAGestureEnabled) {
        [coordinator start];
    } else {
        [coordinator stop];
    }
}

static void AZRAApplyPreferences(void) {

    AZRALoadPreferences();

    AZRASynchronizeCoordinator();

    NSLog(@"[AZRA Gesture] Preferences applied. Enabled: %d",
          AZRAGestureEnabled);
}

static void AZRAPreferenceChanged(
    CFNotificationCenterRef center,
    void *observer,
    CFStringRef name,
    const void *object,
    CFDictionaryRef userInfo
) {

    dispatch_async(dispatch_get_main_queue(), ^{
        AZRAApplyPreferences();
    });
}

%ctor {
    @autoreleasepool {

        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            NULL,
            AZRAPreferenceChanged,
            CFSTR("com.azra.gesturecontrol/preferences.changed"),
            NULL,
            CFNotificationSuspensionBehaviorCoalesce
        );

        dispatch_async(dispatch_get_main_queue(), ^{
            AZRAApplyPreferences();
        });

        NSLog(@"[AZRA Gesture] SpringBoard integration initialized.");
    }
}
