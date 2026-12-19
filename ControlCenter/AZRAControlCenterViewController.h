#import <UIKit/UIKit.h>
#import <ControlCenterUIKit/CCUIContentModuleContentViewController.h>

NS_ASSUME_NONNULL_BEGIN

@interface AZRAControlCenterViewController : UIViewController
    <CCUIContentModuleContentViewController>

/// Current gesture-control state.
@property (nonatomic, assign, getter=isEnabled) BOOL enabled;

/// Refresh the displayed state.
- (void)refreshState;

/// Toggle gesture control.
- (void)toggleGestureControl;

@end

NS_ASSUME_NONNULL_END
