
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#import <ControlCenterUIKit/CCUIContentModule.h>
#import <ControlCenterUIKit/CCUIContentModuleContentViewController.h>

@class AZRAControlCenterViewController;

NS_ASSUME_NONNULL_BEGIN

@interface AZRAControlCenterModule : NSObject <CCUIContentModule>

@property (nonatomic, strong, readonly)
    UIViewController<CCUIContentModuleContentViewController>
    *contentViewController;

@end

NS_ASSUME_NONNULL_END
