#import "AZRAControlCenterViewController.h"
#import "../Core/AZControlCenterModule.h"

@interface AZRAControlCenterViewController ()

@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UILabel *statusLabel;

@end

@implementation AZRAControlCenterViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = UIColor.clearColor;

    [self setupInterface];
    [self refreshState];
}

- (void)setupInterface {

    self.toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];

    self.toggleButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.toggleButton.layer.cornerRadius = 24.0;
    self.toggleButton.clipsToBounds = YES;

    [self.toggleButton addTarget:self
                          action:@selector(toggleGestureControl)
                forControlEvents:UIControlEventTouchUpInside];

    [self.view addSubview:self.toggleButton];

    self.statusLabel = [[UILabel alloc] init];

    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusLabel.font = [UIFont systemFontOfSize:13
                                               weight:UIFontWeightSemibold];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.textColor = UIColor.labelColor;

    [self.view addSubview:self.statusLabel];

    [NSLayoutConstraint activateConstraints:@[

        [self.toggleButton.centerXAnchor
            constraintEqualToAnchor:self.view.centerXAnchor],

        [self.toggleButton.topAnchor
            constraintEqualToAnchor:self.view.topAnchor
                           constant:12],

        [self.toggleButton.widthAnchor
            constraintEqualToConstant:48],

        [self.toggleButton.heightAnchor
            constraintEqualToConstant:48],

        [self.statusLabel.topAnchor
            constraintEqualToAnchor:self.toggleButton.bottomAnchor
                           constant:6],

        [self.statusLabel.centerXAnchor
            constraintEqualToAnchor:self.view.centerXAnchor],

        [self.statusLabel.bottomAnchor
            constraintLessThanOrEqualToAnchor:self.view.bottomAnchor
                                     constant:-8]
    ]];

}

- (void)refreshState {

    [self refreshModuleState];
}

- (void)refreshModuleState {

    BOOL enabled =
        [AZRAControlCenterModule sharedModule].isEnabled;

    self.enabled = enabled;

    NSString *symbol = enabled
        ? @"hand.raised.fingers.spread.fill"
        : @"hand.raised.fingers.spread";

    UIImage *image =
        [UIImage systemImageNamed:symbol];

    [self.toggleButton setImage:image
                       forState:UIControlStateNormal];

    self.toggleButton.tintColor = enabled
        ? UIColor.whiteColor
        : UIColor.labelColor;

    self.toggleButton.backgroundColor = enabled
        ? [UIColor colorWithRed:0.60
                          green:0.43
                           blue:0.27
                          alpha:1.0]
        : [UIColor.secondarySystemBackgroundColor];

    self.statusLabel.text = enabled
        ? @"AZRA Gesture ON"
        : @"AZRA Gesture OFF";

    [self.toggleButton setNeedsLayout];
}

- (void)toggleGestureControl {

    BOOL newState = !self.enabled;

    [[AZRAControlCenterModule sharedModule]
        setEnabled:newState];

    [self refreshModuleState];
}

@end
