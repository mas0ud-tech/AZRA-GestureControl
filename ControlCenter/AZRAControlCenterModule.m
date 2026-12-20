
#import "AZRAControlCenterModule.h"

#import <UIKit/UIKit.h>
#import <notify.h>

static NSString *const AZRAPreferencePath =
    @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist";

static const char *AZRAPreferenceNotification =
    "com.azra.gesturecontrol/preferences.changed";

@implementation AZRAControlCenterModule

#pragma mark - State

- (BOOL)isSelected {

    NSDictionary *preferences =
        [NSDictionary dictionaryWithContentsOfFile:
            AZRAPreferencePath];

    return [preferences[@"Enabled"] boolValue];
}

- (void)setSelected:(BOOL)selected {

    NSMutableDictionary *preferences =
        [NSMutableDictionary dictionaryWithContentsOfFile:
            AZRAPreferencePath];

    if (!preferences) {
        preferences = [NSMutableDictionary dictionary];
    }

    preferences[@"Enabled"] = @(selected);

    if (![preferences writeToFile:AZRAPreferencePath
                       atomically:YES]) {

        NSLog(@"[AZRA Gesture] Failed to save preferences.");
        return;
    }

    notify_post(AZRAPreferenceNotification);

    NSLog(@"[AZRA Gesture] Enabled: %d", selected);
}

#pragma mark - Icons

- (UIImage *)iconGlyph {

    return [UIImage imageNamed:@"icon"
                      inBundle:[NSBundle bundleForClass:self.class]
 compatibleWithTraitCollection:nil];
}

- (UIImage *)selectedIconGlyph {

    return [UIImage imageNamed:@"icon-selected"
                      inBundle:[NSBundle bundleForClass:self.class]
 compatibleWithTraitCollection:nil];
}

- (UIColor *)selectedColor {
    return [UIColor systemBlueColor];
}

@end
