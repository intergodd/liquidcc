#import <MetalKit/MetalKit.h>
#import <simd/simd.h>
#import "../Performance/Profile.h"
// 16-byte aligned layout shared with GlassShaders.metal.
typedef struct {
    vector_float4 boxes[24];
    vector_float4 radii[24];
    vector_float4 material; // refraction, transparency, highlight, quality
    vector_float4 geometry; // count, lightX, lightY, compositeBackground
} LCGlassUniforms;
@interface LCGlassRenderer : NSObject <MTKViewDelegate>
@property(nonatomic) LCGlassUniforms uniforms;
@property(nonatomic,strong,readonly) id<MTLDevice> device;
// Caller supplies a texture owned by this device. No screen-reading fallback exists.
- (instancetype)initWithView:(MTKView *)view shaderURL:(NSURL *)url error:(NSError **)error;
- (BOOL)setBackgroundTexture:(id<MTLTexture>)texture;
- (void)invalidate;
@end
