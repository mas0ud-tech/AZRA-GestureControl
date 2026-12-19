
#import "AZRAControlCenterModule.h"

#import <UIKit/UIKit.h>
#import <notify.h>

static NSString *const AZRAPreferencePath =
    @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist";

static const char *AZRAPreferenceNotification =
    "com.azra.gesturecontrol/preferences.changed";

@implementation AZRAControlCenterModule

#pragma mark - Module State

- (BOOL)isSelected {

    NSDictionary *preferences =
        [NSDictionary dictionaryWithContentsOfFile:
            AZRAPreferencePath];

    id value = preferences[@"Enabled"];

    if (![value respondsToSelector:@selector(boolValue)]) {
        return NO;
    }

    return [value boolValue];
}

- (void)setSelected:(BOOL)selected {

    NSMutableDictionary *preferences =
        [NSMutableDictionary dictionaryWithContentsOfFile:
            AZRAPreferencePath];

    if (!preferences) {
        preferences = [NSMutableDictionary dictionary];
    }

    preferences[@"Enabled"] = @(selected);

    BOOL saved =
        [preferences writeToFile:AZRAPreferencePath
                      atomically:YES];

    if (!saved) {
        NSLog(@"[AZRA Gesture] Failed to save preferences.");
        return;
    }

    notify_post(AZRAPreferenceNotification);

    NSLog(@"[AZRA Gesture] Control Center state: %d",
          selected);
}

#pragma mark - Module Appearance

- (UIImage *)iconGlyph {

    if (@available(iOS 13.0, *)) {
        return [UIImage systemImageNamed:@"hand.tap"];
    }

    return nil;
}

- (UIImage *)selectedIconGlyph {

    if (@available(iOS 13.0, *)) {
        return [UIImage systemImageNamed:@"hand.tap.fill"];
    }

    return nil;
}

- (UIColor *)selectedColor {
    return [UIColor systemBlueColor];
}

@end
