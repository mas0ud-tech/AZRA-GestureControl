#import "AZControlCenterModule.h"
#import "AZGestureCoordinator.h"

@interface AZControlCenterModule ()

@property (nonatomic, assign, readwrite, getter=isEnabled) BOOL enabled;

@end

@implementation AZControlCenterModule

static NSString *const AZRAEnabledKey = @"Enabled";

+ (instancetype)sharedModule {
    static AZControlCenterModule *module;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        module = [[AZControlCenterModule alloc] init];
    });

    return module;
}

- (instancetype)init {
    self = [super init];

    if (self) {
        [self refreshState];
    }

    return self;
}

- (void)refreshState {
    NSDictionary *preferences =
        [NSDictionary dictionaryWithContentsOfFile:
            @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist"];

    self.enabled = [preferences[AZRAEnabledKey] boolValue];
}

- (void)setEnabled:(BOOL)enabled {
    self.enabled = enabled;

    NSString *path =
        @"/var/mobile/Library/Preferences/com.azra.gesturecontrol.plist";

    NSMutableDictionary *preferences =
        [[NSMutableDictionary alloc] initWithContentsOfFile:path];

    if (!preferences) {
        preferences = [NSMutableDictionary dictionary];
    }

    preferences[AZRAEnabledKey] = @(enabled);

    [preferences writeToFile:path atomically:YES];

    CFNotificationCenterPostNotification(
        CFNotificationCenterGetDarwinNotifyCenter(),
        CFSTR("com.azra.gesturecontrol/preferences.changed"),
        NULL,
        NULL,
        YES
    );

    if (enabled) {
        [[AZGestureCoordinator sharedCoordinator] start];
    } else {
        [[AZGestureCoordinator sharedCoordinator] stop];
    }

    NSLog(@"[AZRA Gesture] Control Center state: %d", enabled);
}

- (void)toggleEnabled {
    [self setEnabled:!self.enabled];
}

@end
