#include "Device.h"
#include <CoreGraphics/CoreGraphics.h>
#include <dispatch/dispatch.h>
#include <dlfcn.h>

// Contact layout from the macOS MultitouchSupport ABI.
// Reference: Kyome22/OpenMultitouchSupport, OpenMTInternal.h.
typedef struct {
    int frame;
    double timestamp;
    int identifier, state, finger, hand;
    float x, y, dx, dy, size, pressure, angle, major, minor;
    float absolute[4];
    int reserved[2];
    float density;
} Contact;

typedef void (*FrameHandler)(void *, Contact *, int, double, int);
static void *device;
static TouchHandler deliver;
static void (*unregisterFrame)(void *, FrameHandler);
static int (*stopDevice)(void *);
static void (*releaseDevice)(void *);
static unsigned generation;

static void receiveFrame(void *source, Contact *contacts, int count, double time, int frame) {
    Contact first = {0};
    int active = 0;
    for (int i = 0; i < count; i++) {
        if (contacts[i].state == 3 || contacts[i].state == 4) {
            first = contacts[i];
            active++;
        }
    }
    unsigned current = __atomic_load_n(&generation, __ATOMIC_RELAXED);
    dispatch_async(dispatch_get_main_queue(), ^{
        if (source == device && current == generation)
            deliver(active, first.identifier, first.x, first.y);
    });
}

bool startTrackpad(TouchHandler handler) {
    if (device) return true;
    static void *framework;
    if (!framework)
        framework = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_LAZY);
    if (!framework) return false;

    void *(*create)(void) = dlsym(framework, "MTDeviceCreateDefault");
    void (*registerFrame)(void *, FrameHandler) = dlsym(framework, "MTRegisterContactFrameCallback");
    int (*start)(void *, int) = dlsym(framework, "MTDeviceStart");
    unregisterFrame = dlsym(framework, "MTUnregisterContactFrameCallback");
    stopDevice = dlsym(framework, "MTDeviceStop");
    releaseDevice = dlsym(framework, "MTDeviceRelease");
    if (!create || !registerFrame || !start || !unregisterFrame || !stopDevice || !releaseDevice)
        return false;

    device = create();
    if (!device) return false;
    deliver = handler;
    registerFrame(device, receiveFrame);
    if (start(device, 0) == 0) return true;
    stopTrackpad();
    return false;
}

void stopTrackpad(void) {
    if (!device) return;
    unregisterFrame(device, receiveFrame);
    stopDevice(device);
    releaseDevice(device);
    device = NULL;
    __atomic_add_fetch(&generation, 1, __ATOMIC_RELAXED);
}

static void *displaySymbol(const char *name) {
    static void *framework;
    if (!framework)
        framework = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY);
    return framework ? dlsym(framework, name) : NULL;
}

static CGDirectDisplayID internalDisplay(void) {
    CGDirectDisplayID displays[16];
    uint32_t count = 0;
    if (CGGetOnlineDisplayList(16, displays, &count) == kCGErrorSuccess) {
        for (uint32_t i = 0; i < count; i++)
            if (CGDisplayIsBuiltin(displays[i])) return displays[i];
    }
    return 0;
}

float screenBrightness(void) {
    int (*get)(CGDirectDisplayID, float *) = displaySymbol("DisplayServicesGetBrightness");
    CGDirectDisplayID display = internalDisplay();
    float value = -1;
    return display && get && get(display, &value) == 0 ? value : -1;
}

bool setScreenBrightness(float value) {
    int (*set)(CGDirectDisplayID, float) = displaySymbol("DisplayServicesSetBrightness");
    CGDirectDisplayID display = internalDisplay();
    return display && set && set(display, value) == 0;
}
