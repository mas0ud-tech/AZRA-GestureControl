#import "AZMediaMonitor.h"
#import <objc/message.h>

@interface AZMediaMonitor ()

@property (nonatomic, assign, readwrite, getter=isPlaying) BOOL playing;
@property (nonatomic, assign) BOOL monitoring;

@end

@implementation AZMediaMonitor

+ (instancetype)sharedMonitor {
    static AZMediaMonitor *monitor;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        monitor = [[AZMediaMonitor alloc] init];
    });

    return monitor;
}

- (instancetype)init {
    self = [super init];

    if (self) {
        _playing = NO;
        _monitoring = NO;
    }

    return self;
}

- (void)startMonitoring {
    if (self.monitoring) {
        return;
    }

    self.monitoring = YES;

    /*
     MediaRemote is a private system framework.
     Symbols are resolved dynamically to avoid
     a direct link-time dependency.
    */

    NSNotificationCenter *center =
        [NSNotificationCenter defaultCenter];

    [center addObserver:self
               selector:@selector(refreshPlaybackState)
                   name:@"kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification"
                 object:nil];

    [center addObserver:self
               selector:@selector(refreshPlaybackState)
                   name:@"kMRMediaRemoteNowPlayingApplicationDidChangeNotification"
                 object:nil];

    [self refreshPlaybackState];

    NSLog(@"[AZRA Gesture] Media monitoring started.");
}

- (void)stopMonitoring {
    if (!self.monitoring) {
        return;
    }

    [[NSNotificationCenter defaultCenter] removeObserver:self];

    self.monitoring = NO;

    [self updatePlaybackState:NO];

    NSLog(@"[AZRA Gesture] Media monitoring stopped.");
}

- (void)refreshPlaybackState {
    if (!self.monitoring) {
        return;
    }

    Class mediaRemoteClass = NSClassFromString(@"MRMediaRemote");

    if (!mediaRemoteClass) {
        NSLog(@"[AZRA Gesture] MediaRemote class unavailable.");
        return;
    }

    /*
     Playback state will be connected to the
     MediaRemote private API implementation.
     */

    NSLog(@"[AZRA Gesture] Playback state refresh requested.");
}

- (void)updatePlaybackState:(BOOL)isPlaying {
    if (self.playing == isPlaying) {
        return;
    }

    self.playing = isPlaying;

    id<AZMediaMonitorDelegate> delegate = self.delegate;

    if (delegate) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [delegate mediaMonitorPlaybackStateChanged:isPlaying];
        });
    }

    NSLog(@"[AZRA Gesture] Playback state: %d", isPlaying);
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
