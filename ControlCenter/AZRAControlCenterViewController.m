
#import "AZRAControlCenterViewController.h"

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <notify.h>

static NSString *const AZRAPreferencePath =
    @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist";

static NSString *const AZRAPreferenceChangedNotification =
    @"com.azra.gesturecontrol/preferences.changed";

@interface AZRAControlCenterViewController ()

@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UILabel *statusLabel;

@end

@implementation AZRAControlCenterViewController

#pragma mark - View Lifecycle

- (void)viewDidLoad {

    [super viewDidLoad];

    self.view.backgroundColor =
        [UIColor secondarySystemBackgroundColor];

    [self setupInterface];

    [self refreshState];
}

- (void)viewWillAppear:(BOOL)animated {

    [super viewWillAppear:animated];

    [self refreshState];
}

#pragma mark - Interface

- (void)setupInterface {

    self.statusLabel = [[UILabel alloc] init];

    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.font =
        [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];

    self.statusLabel.textColor =
        [UIColor secondaryLabelColor];

    [self.view addSubview:self.statusLabel];

    self.toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];

    self.toggleButton.translatesAutoresizingMaskIntoConstraints = NO;

    self.toggleButton.titleLabel.font =
        [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];

    self.toggleButton.layer.cornerRadius = 12;
    self.toggleButton.clipsToBounds = YES;

    [self.toggleButton addTarget:self
                          action:@selector(toggleGestureControl)
                forControlEvents:UIControlEventTouchUpInside];

    [self.view addSubview:self.toggleButton];

    [NSLayoutConstraint activateConstraints:@[

        [self.statusLabel.topAnchor
            constraintEqualToAnchor:self.view.topAnchor
                           constant:12],

        [self.statusLabel.leadingAnchor
            constraintEqualToAnchor:self.view.leadingAnchor
                           constant:12],

        [self.statusLabel.trailingAnchor
            constraintEqualToAnchor:self.view.trailingAnchor
                           constant:-12],

        [self.toggleButton.topAnchor
            constraintEqualToAnchor:self.statusLabel.bottomAnchor
                           constant:10],

        [self.toggleButton.leadingAnchor
            constraintEqualToAnchor:self.view.leadingAnchor
                           constant:12],

        [self.toggleButton.trailingAnchor
            constraintEqualToAnchor:self.view.trailingAnchor
                           constant:-12],

        [self.toggleButton.bottomAnchor
            constraintEqualToAnchor:self.view.bottomAnchor
                           constant:-12],

        [self.toggleButton.heightAnchor
            constraintGreaterThanOrEqualToConstant:42]
    ]];
}

#pragma mark - Preferences

- (NSDictionary *)readPreferences {

    NSDictionary *preferences =
        [NSDictionary dictionaryWithContentsOfFile:
            AZRAPreferencePath];

    return preferences ?: @{};
}

- (void)saveEnabledState:(BOOL)enabled {

    NSMutableDictionary *preferences =
        [[self readPreferences] mutableCopy];

    preferences[@"Enabled"] = @(enabled);

    BOOL saved =
        [preferences writeToFile:AZRAPreferencePath
                      atomically:YES];

    if (!saved) {

        NSLog(@"[AZRA Gesture] Failed to save preferences.");

        return;
    }

    notify_post(
        [AZRAPreferenceChangedNotification UTF8String]
    );

    NSLog(@"[AZRA Gesture] Control Center state saved: %d",
          enabled);
}

#pragma mark - State

- (void)refreshState {

    NSDictionary *preferences =
        [self readPreferences];

    id enabledValue = preferences[@"Enabled"];

    self.enabled =
        [enabledValue respondsToSelector:@selector(boolValue)]
        ? [enabledValue boolValue]
        : NO;

    [self updateInterface];
}

- (void)updateInterface {

    if (!self.isViewLoaded) {
        return;
    }

    if (self.enabled) {

        self.statusLabel.text = @"Gesture Control فعال است";

        [self.toggleButton
            setTitle:@"غیرفعال کردن"
            forState:UIControlStateNormal];

        self.toggleButton.backgroundColor =
            [UIColor systemGreenColor];

        [self.toggleButton setTitleColor:
            [UIColor whiteColor]
                              forState:UIControlStateNormal];

    } else {

        self.statusLabel.text = @"Gesture Control غیرفعال است";

        [self.toggleButton
            setTitle:@"فعال کردن"
            forState:UIControlStateNormal];

        self.toggleButton.backgroundColor =
            [UIColor tertiarySystemFillColor];

        [self.toggleButton setTitleColor:
            [UIColor labelColor]
                              forState:UIControlStateNormal];
    }
}

#pragma mark - Toggle

- (void)toggleGestureControl {

    self.enabled = !self.enabled;

    [self saveEnabledState:self.enabled];

    [self updateInterface];
}

@end
