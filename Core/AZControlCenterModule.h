#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface AZControlCenterModule : NSObject

@property (nonatomic, assign, readonly, getter=isEnabled) BOOL enabled;

/// Shared module instance.
+ (instancetype)sharedModule;

/// Enable or disable gesture control.
- (void)setEnabled:(BOOL)enabled;

/// Toggle the current enabled state.
- (void)toggleEnabled;

/// Refresh the module state.
- (void)refreshState;

@end

NS_ASSUME_NONNULL_END
