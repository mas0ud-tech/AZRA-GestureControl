
#import "AZRAControlCenterViewController.h"

#import <notify.h>

static NSString *const AZRAPreferencePath =
    @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist";

static const char *AZRAPreferenceNotification =
    "com.azra.gesturecontrol/preferences.changed";

@interface AZRAControlCenterViewController ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *toggleButton;

@end

@implementation AZRAControlCenterViewController

#pragma mark - Lifecycle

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

    UIStackView *stack =
        [[UIStackView alloc] init];

    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.distribution = UIStackViewDistributionEqualSpacing;
    stack.spacing = 12.0;
    stack.translatesAutoresizingMaskIntoConstraints = NO;

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.text = @"AZRA Gesture Control";
    self.titleLabel.font =
        [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    self.titleLabel.textColor = UIColor.labelColor;

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.font =
        [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    self.statusLabel.textColor =
        UIColor.secondaryLabelColor;

    self.toggleButton =
        [UIButton buttonWithType:UIButtonTypeSystem];

    self.toggleButton.titleLabel.font =
        [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];

    self.toggleButton.layer.cornerRadius = 12.0;
    self.toggleButton.contentEdgeInsets =
        UIEdgeInsetsMake(10, 24, 10, 24);

    [self.toggleButton addTarget:self
                          action:@selector(toggleGestureControl)
                forControlEvents:UIControlEventTouchUpInside];

    [stack addArrangedSubview:self.titleLabel];
    [stack addArrangedSubview:self.statusLabel];
    [stack addArrangedSubview:self.toggleButton];

    [self.view addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor
            constraintEqualToAnchor:self.view.centerXAnchor],

        [stack.centerYAnchor
            constraintEqualToAnchor:self.view.centerYAnchor],

        [stack.leadingAnchor
            constraintGreaterThanOrEqualToAnchor:
                self.view.leadingAnchor constant:12],

        [stack.trailingAnchor
            constraintLessThanOrEqualToAnchor:
                self.view.trailingAnchor constant:-12]
    ]];
}

#pragma mark - Preferences

- (BOOL)readEnabledPreference {

    NSDictionary *preferences =
        [NSDictionary dictionaryWithContentsOfFile:
            AZRAPreferencePath];

    id value = preferences[@"Enabled"];

    if (![value respondsToSelector:@selector(boolValue)]) {
        return NO;
    }

    return [value boolValue];
}

- (void)writeEnabledPreference:(BOOL)enabled {

    NSMutableDictionary *preferences =
        [NSMutableDictionary dictionaryWithContentsOfFile:
            AZRAPreferencePath];

    if (!preferences) {
        preferences = [NSMutableDictionary dictionary];
    }

    preferences[@"Enabled"] = @(enabled);

    BOOL saved =
        [preferences writeToFile:AZRAPreferencePath
                      atomically:YES];

    if (!saved) {
        NSLog(@"[AZRA Gesture] Failed to save preferences.");
        return;
    }

    notify_post(AZRAPreferenceNotification);
}

#pragma mark - State

- (void)refreshState {

    self.enabled = [self readEnabledPreference];

    if (self.enabled) {

        self.statusLabel.text = @"Gesture Control is enabled";

        [self.toggleButton
            setTitle:@"Turn Off"
            forState:UIControlStateNormal];

        self.toggleButton.backgroundColor =
            [UIColor systemGreenColor];

        [self.toggleButton setTitleColor:
            UIColor.whiteColor
            forState:UIControlStateNormal];

    } else {

        self.statusLabel.text = @"Gesture Control is disabled";

        [self.toggleButton
            setTitle:@"Turn On"
            forState:UIControlStateNormal];

        self.toggleButton.backgroundColor =
            [UIColor tertiarySystemFillColor];

        [self.toggleButton setTitleColor:
            UIColor.labelColor
            forState:UIControlStateNormal];
    }
}

- (void)toggleGestureControl {

    BOOL newState = !self.enabled;

    [self writeEnabledPreference:newState];

    [self refreshState];
}

@end
