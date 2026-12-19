
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>

#import "Core/AZGestureCoordinator.h"

static NSString *const AZRAPreferencePath =
    @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist";

static CFStringRef const AZRAPreferenceNotification =
    CFSTR("com.azra.gesturecontrol/preferences.changed");

static BOOL AZRAGestureEnabled = NO;

#pragma mark - Preferences

static BOOL AZRAReadEnabledPreference(void) {

    NSDictionary *preferences =
        [NSDictionary dictionaryWithContentsOfFile:
            AZRAPreferencePath];

    id value = preferences[@"Enabled"];

    if (![value respondsToSelector:@selector(boolValue)]) {
        return NO;
    }

    return [value boolValue];
}

#pragma mark - Coordinator

static void AZRAApplyPreferences(void) {

    BOOL enabled = AZRAReadEnabledPreference();

    AZRAGestureEnabled = enabled;

    AZGestureCoordinator *coordinator =
        [AZGestureCoordinator sharedCoordinator];

    if (enabled) {
        [coordinator start];
    } else {
        [coordinator stop];
    }

    NSLog(@"[AZRA Gesture] Preferences applied: %d",
          enabled);
}

#pragma mark - Notification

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

#pragma mark - Initialization

%ctor {

    @autoreleasepool {

        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            NULL,
            AZRAPreferenceChanged,
            AZRAPreferenceNotification,
            NULL,
            CFNotificationSuspensionBehaviorCoalesce
        );

        dispatch_async(dispatch_get_main_queue(), ^{
            AZRAApplyPreferences();
        });

        NSLog(@"[AZRA Gesture] SpringBoard integration initialized.");
    }
}
