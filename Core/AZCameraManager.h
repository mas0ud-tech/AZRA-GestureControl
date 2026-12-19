
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface AZCameraManager : NSObject

@property (nonatomic, readonly, getter=isRunning) BOOL running;

+ (instancetype)sharedManager;

/// Request camera permission and start the front camera.
- (void)startCamera;

/// Stop the camera and release capture resources.
- (void)stopCamera;

/// Current camera authorization status.
- (BOOL)isCameraAuthorized;

@end

NS_ASSUME_NONNULL_END
