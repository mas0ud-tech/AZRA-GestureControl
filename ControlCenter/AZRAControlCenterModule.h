
#import <Foundation/Foundation.h>
#import <ControlCenterUIKit/CCUIContentModule.h>

@class AZRAControlCenterViewController;

NS_ASSUME_NONNULL_BEGIN

@interface AZRAControlCenterModule : NSObject <CCUIContentModule>

@property (nonatomic, strong, readonly)
    AZRAControlCenterViewController *contentViewController;

@end

NS_ASSUME_NONNULL_END
