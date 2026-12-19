
#import "AZRAControlCenterModule.h"
#import "AZRAControlCenterViewController.h"

@interface AZRAControlCenterModule ()

@property (nonatomic, strong, readwrite)
    AZRAControlCenterViewController *contentViewController;

@end

@implementation AZRAControlCenterModule

- (instancetype)init {

    self = [super init];

    if (self) {

        _contentViewController =
            [[AZRAControlCenterViewController alloc]
                initWithNibName:nil
                         bundle:nil];
    }

    return self;
}

- (UIViewController *)contentViewControllerForContext:(id)context {

    return self.contentViewController;
}

@end
