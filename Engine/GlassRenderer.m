#import "GlassRenderer.h"
@interface LCGlassRenderer ()
@property(nonatomic,strong,readwrite) id<MTLDevice> device;
@property(nonatomic,strong) id<MTLCommandQueue> queue;
@property(nonatomic,strong) id<MTLRenderPipelineState> pipeline;
@property(nonatomic,strong) id<MTLTexture> texture;
@property(nonatomic,weak) MTKView *view;
@property(nonatomic,strong) dispatch_semaphore_t inFlight;
@end
@implementation LCGlassRenderer
- (instancetype)initWithView:(MTKView *)view shaderURL:(NSURL *)url error:(NSError **)error {
    if (!(self = [super init])) return nil;
    _device = view.device ?: MTLCreateSystemDefaultDevice();
    if (!_device) return nil;
    NSString *source = [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:error];
    if (!source) return nil;
    // Runtime compilation is supported on iOS; this source never invokes xcrun on Linux.
    id<MTLLibrary> library = [_device newLibraryWithSource:source options:nil error:error];
    if (!library) return nil;
    MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
    d.vertexFunction = [library newFunctionWithName:@"lcVertex"];
    d.fragmentFunction = [library newFunctionWithName:@"lcFragment"];
    d.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
    _pipeline = [_device newRenderPipelineStateWithDescriptor:d error:error];
    if (!_pipeline) return nil;
    _queue = [_device newCommandQueue]; if (!_queue) return nil;
    _inFlight = dispatch_semaphore_create(1);
    _view = view; view.device = _device; view.colorPixelFormat = MTLPixelFormatBGRA8Unorm;
    view.opaque = NO; view.clearColor = MTLClearColorMake(0,0,0,0);
    view.paused = YES; view.enableSetNeedsDisplay = YES; view.delegate = self;
    return self;
}
- (BOOL)setBackgroundTexture:(id<MTLTexture>)texture {
    NSAssert(NSThread.isMainThread, @"Use main thread");
    if (texture && (texture.device != self.device || texture.textureType != MTLTextureType2D || texture.width == 0 || texture.height == 0)) return NO;
    self.texture = texture;
    [self.view setNeedsDisplay]; return YES;
}
- (void)setUniforms:(LCGlassUniforms)uniforms { _uniforms = uniforms; [self.view setNeedsDisplay]; }
- (void)drawInMTKView:(MTKView *)view {
    // Event-driven, one command buffer at a time; skip hidden scenes and missing textures.
    if (!self.texture || !view.window || view.hidden || UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
    if (dispatch_semaphore_wait(self.inFlight, DISPATCH_TIME_NOW) != 0) return;
    MTLRenderPassDescriptor *pass = view.currentRenderPassDescriptor;
    id<CAMetalDrawable> drawable = view.currentDrawable;
    if (!pass || !drawable) { dispatch_semaphore_signal(self.inFlight); return; }
    id<MTLCommandBuffer> command = [self.queue commandBuffer];
    id<MTLRenderCommandEncoder> encoder = [command renderCommandEncoderWithDescriptor:pass];
    if (!command || !encoder) { dispatch_semaphore_signal(self.inFlight); return; }
    [encoder setRenderPipelineState:self.pipeline];
    LCGlassUniforms u = self.uniforms;
    [encoder setFragmentBytes:&u length:sizeof(u) atIndex:0];
    [encoder setFragmentTexture:self.texture atIndex:0];
    [encoder drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];
    [encoder endEncoding]; [command presentDrawable:drawable];
    dispatch_semaphore_t semaphore = self.inFlight;
    [command addCompletedHandler:^(id<MTLCommandBuffer> buffer) { dispatch_semaphore_signal(semaphore); }];
    [command commit];
}
- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size { [view setNeedsDisplay]; }
- (void)invalidate { self.view.delegate = nil; self.texture = nil; [self.view releaseDrawables]; }
@end
