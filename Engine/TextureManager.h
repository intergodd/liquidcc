#import <Metal/Metal.h>
// Synthetic calibration pattern only. Never obtains any iOS screen or wallpaper pixels.
id<MTLTexture> LCCreateCalibrationTexture(id<MTLDevice> device);
