
#import <UIKit/UIKit.h>
#import <ControlCenterUIKit/CCUIContentModuleContentViewController.h>

NS_ASSUME_NONNULL_BEGIN

@interface AZRAControlCenterViewController : UIViewController
    <CCUIContentModuleContentViewController>

@property (nonatomic, assign, getter=isEnabled) BOOL enabled;

- (void)refreshState;
- (void)toggleGestureControl;

@end

NS_ASSUME_NONNULL_END
