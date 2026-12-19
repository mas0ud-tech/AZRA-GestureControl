
#import "AZMediaMonitor.h"

#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <dlfcn.h>

typedef void (^AZMediaPlayingCompletion)(Boolean isPlaying);

typedef void (*AZMediaGetPlayingFunction)(
    dispatch_queue_t queue,
    AZMediaPlayingCompletion completion
);

typedef void (*AZMediaRegisterNotificationsFunction)(
    dispatch_queue_t queue
);

typedef void (*AZMediaUnregisterNotificationsFunction)(void);

@interface AZMediaMonitor ()

@property (nonatomic, assign, readwrite, getter=isPlaying) BOOL playing;
@property (nonatomic, assign) BOOL monitoring;

@property (nonatomic, assign) void *mediaRemoteHandle;

@property (nonatomic, assign) AZMediaGetPlayingFunction getPlayingFunction;
@property (nonatomic, assign) AZMediaRegisterNotificationsFunction registerFunction;
@property (nonatomic, assign) AZMediaUnregisterNotificationsFunction unregisterFunction;

@end

@implementation AZMediaMonitor

#pragma mark - Singleton

+ (instancetype)sharedMonitor {

    static AZMediaMonitor *monitor;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        monitor = [[AZMediaMonitor alloc] init];
    });

    return monitor;
}

#pragma mark - Initialization

- (instancetype)init {

    self = [super init];

    if (self) {
        _playing = NO;
        _monitoring = NO;

        [self loadMediaRemoteFunctions];
    }

    return self;
}

- (void)dealloc {

    [self stopMonitoring];

    if (self.mediaRemoteHandle) {
        dlclose(self.mediaRemoteHandle);
        self.mediaRemoteHandle = NULL;
    }
}

#pragma mark - Load MediaRemote

- (void)loadMediaRemoteFunctions {

    NSString *frameworkPath =
        @"/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote";

    self.mediaRemoteHandle =
        dlopen(frameworkPath.UTF8String, RTLD_NOW);

    if (!self.mediaRemoteHandle) {

        NSLog(@"[AZRA Gesture] Cannot load MediaRemote: %s",
              dlerror());

        return;
    }

    self.getPlayingFunction =
        (AZMediaGetPlayingFunction)
        dlsym(self.mediaRemoteHandle,
              "MRMediaRemoteGetNowPlayingApplicationIsPlaying");

    self.registerFunction =
        (AZMediaRegisterNotificationsFunction)
        dlsym(self.mediaRemoteHandle,
              "MRMediaRemoteRegisterForNowPlayingNotifications");

    self.unregisterFunction =
        (AZMediaUnregisterNotificationsFunction)
        dlsym(self.mediaRemoteHandle,
              "MRMediaRemoteUnregisterForNowPlayingNotifications");

    if (!self.getPlayingFunction) {
        NSLog(@"[AZRA Gesture] MediaRemote playback function unavailable.");
    }

    NSLog(@"[AZRA Gesture] MediaRemote loaded. Playback API: %d",
          self.getPlayingFunction != NULL);
}

#pragma mark - Start Monitoring

- (void)startMonitoring {

    if (self.monitoring) {
        return;
    }

    self.monitoring = YES;

    NSNotificationCenter *center =
        [NSNotificationCenter defaultCenter];

    [center addObserver:self
               selector:@selector(mediaStateDidChange:)
                   name:@"kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification"
                 object:nil];

    [center addObserver:self
               selector:@selector(mediaStateDidChange:)
                   name:@"kMRMediaRemoteNowPlayingApplicationDidChangeNotification"
                 object:nil];

    [center addObserver:self
               selector:@selector(mediaStateDidChange:)
                   name:@"kMRMediaRemoteNowPlayingInfoDidChangeNotification"
                 object:nil];

    if (self.registerFunction) {
        self.registerFunction(dispatch_get_main_queue());
    }

    NSLog(@"[AZRA Gesture] Media monitoring started.");

    [self refreshPlaybackState];
}

#pragma mark - Stop Monitoring

- (void)stopMonitoring {

    if (!self.monitoring) {
        return;
    }

    self.monitoring = NO;

    [[NSNotificationCenter defaultCenter]
        removeObserver:self];

    if (self.unregisterFunction) {
        self.unregisterFunction();
    }

    [self updatePlayingState:NO];

    NSLog(@"[AZRA Gesture] Media monitoring stopped.");
}

#pragma mark - Notifications

- (void)mediaStateDidChange:(NSNotification *)notification {

    if (!self.monitoring) {
        return;
    }

    [self refreshPlaybackState];
}

#pragma mark - Refresh Playback State

- (void)refreshPlaybackState {

    if (!self.monitoring || !self.getPlayingFunction) {
        return;
    }

    __weak typeof(self) weakSelf = self;

    self.getPlayingFunction(
        dispatch_get_main_queue(),
        ^(Boolean isPlaying) {

            __strong typeof(weakSelf) strongSelf = weakSelf;

            if (!strongSelf || !strongSelf.monitoring) {
                return;
            }

            [strongSelf updatePlayingState:(BOOL)isPlaying];
        }
    );
}

#pragma mark - Update State

- (void)updatePlayingState:(BOOL)isPlaying {

    dispatch_async(dispatch_get_main_queue(), ^{

        if (self.playing == isPlaying) {
            return;
        }

        self.playing = isPlaying;

        NSLog(@"[AZRA Gesture] Playback state changed: %@",
              isPlaying ? @"Playing" : @"Stopped");

        id<AZMediaMonitorDelegate> delegate = self.delegate;

        if (delegate &&
            [delegate respondsToSelector:
                @selector(mediaMonitorPlaybackStateChanged:)]) {

            [delegate mediaMonitorPlaybackStateChanged:isPlaying];
        }
    });
}

@end
