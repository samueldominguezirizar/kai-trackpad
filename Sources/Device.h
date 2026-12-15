#include <stdbool.h>

typedef void (*TouchHandler)(int count, int identifier, float x, float y);
bool startTrackpad(TouchHandler handler);
void stopTrackpad(void);
float screenBrightness(void);
bool setScreenBrightness(float value);
