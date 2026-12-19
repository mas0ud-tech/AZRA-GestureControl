
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

static NSString *const AZRAPreferencePath =
    @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist";

static BOOL AZRAGestureEnabled = NO;

static void AZRALoadPreferences(void) {
    NSDictionary *preferences =
        [NSDictionary dictionaryWithContentsOfFile:AZRAPreferencePath];

    AZRAGestureEnabled =
        [preferences[@"Enabled"] respondsToSelector:@selector(boolValue)]
        ? [preferences[@"Enabled"] boolValue]
        : NO;
}

static void AZRAPreferenceChanged(CFNotificationCenterRef center,
                                  void *observer,
                                  CFStringRef name,
                                  const void *object,
                                  CFDictionaryRef userInfo) {
    AZRALoadPreferences();
}

%ctor {
    @autoreleasepool {
        AZRALoadPreferences();

        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            NULL,
            AZRAPreferenceChanged,
            CFSTR("com.azra.gesturecontrol/preferences.changed"),
            NULL,
            CFNotificationSuspensionBehaviorCoalesce
        );

        NSLog(@"[AZRA Gesture] Core initialized. Enabled: %d",
              AZRAGestureEnabled);
    }
}
