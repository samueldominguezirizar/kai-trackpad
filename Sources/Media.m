#import "Media.h"
#import <AppKit/AppKit.h>
#import <dlfcn.h>

// MediaRemote no es un marco público: se carga en tiempo de ejecución y se
// usan solo los selectores que la app necesita. La API moderna
// (MRNowPlayingRequest) es la misma que alimenta el centro de control.

@protocol KAIMediaRequest <NSObject>
- (void)nowPlayingPlayerPathWithCompletion:(void (^)(id _Nullable path))completion;
- (void)sendCommand:(uint32_t)command
            options:(id _Nullable)options
              queue:(dispatch_queue_t)queue
         completion:(void (^ _Nullable)(BOOL ok))completion;
@end

@protocol KAIPlayerPath <NSObject>
- (id _Nullable)client;
@end

@protocol KAIMediaClient <NSObject>
- (NSString * _Nullable)bundleIdentifier;
- (NSString * _Nullable)displayName;
- (int32_t)processIdentifier;
@end

static const char *kaiFrameworkPath = "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote";
static Class kaiRequestClass = Nil;
static BOOL kaiAvailable = NO;

static void KAI_loadMediaRemote(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        void *handle = dlopen(kaiFrameworkPath, RTLD_NOW);
        if (!handle) return;
        Class request = NSClassFromString(@"MRNowPlayingRequest");
        if (!request) return;
        kaiRequestClass = request;
        kaiAvailable = YES;
    });
}

BOOL KAI_mediaRemoteAvailable(void) {
    KAI_loadMediaRemote();
    return kaiAvailable;
}

static id<KAIMediaRequest> KAI_newRequest(void) {
    KAI_loadMediaRemote();
    if (!kaiAvailable) return nil;
    return [[kaiRequestClass alloc] init];
}

void KAI_currentPlayer(MediaNowPlayingBlock completion) {
    id<KAIMediaRequest> request = KAI_newRequest();
    if (!request) {
        dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, nil, 0); });
        return;
    }
    [request nowPlayingPlayerPathWithCompletion:^(id _Nullable path) {
        id<KAIPlayerPath> playerPath = (id<KAIPlayerPath>)path;
        id<KAIMediaClient> client = nil;
        if (playerPath && [playerPath respondsToSelector:@selector(client)]) client = [playerPath client];
        NSString *bundle = [client respondsToSelector:@selector(bundleIdentifier)] ? [client bundleIdentifier] : nil;
        NSString *name = [client respondsToSelector:@selector(displayName)] ? [client displayName] : nil;
        int32_t pid = [client respondsToSelector:@selector(processIdentifier)] ? [client processIdentifier] : 0;
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(bundle, name, pid);
        });
    }];
}

void KAI_sendMediaCommand(int32_t command, MediaCommandBlock completion) {
    id<KAIMediaRequest> request = KAI_newRequest();
    if (!request) {
        dispatch_async(dispatch_get_main_queue(), ^{ completion(NO); });
        return;
    }
    [request sendCommand:(uint32_t)command
                 options:nil
                   queue:dispatch_get_main_queue()
              completion:^(BOOL ok) {
        // La cola ya es la principal, pero el bloque puede llegar desde el
        // worker de MediaRemote; se normaliza para que Swift siempre esté en main.
        if ([NSThread isMainThread]) {
            completion(ok);
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(ok); });
        }
    }];
}
