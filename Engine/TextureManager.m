#import "TextureManager.h"
#import <math.h>
id<MTLTexture> LCCreateCalibrationTexture(id<MTLDevice> device) {
    const NSUInteger w=414,h=896; NSMutableData *data=[NSMutableData dataWithLength:w*h*4];
    unsigned char *p=data.mutableBytes;
    for(NSUInteger y=0;y<h;y++) for(NSUInteger x=0;x<w;x++) {
        float a=expf(-((x-30.f)*(x-30.f)+(y-240.f)*(y-240.f))/65000.f);
        float b=expf(-((x-320.f)*(x-320.f)+(y-630.f)*(y-630.f))/55000.f);
        float band=expf(-powf((float)y-420.f-65.f*sinf((float)x/100.f),2)/500.f);
        float grid=(x%24==0||y%24==0)? .06f:0;
        float rgb[]={.10f+a*.07f+b*.28f+band*.12f+grid,.17f+a*.25f+b*.18f+band*.14f+grid,.21f+a*.12f+b*.08f+band*.14f+grid};
        NSUInteger i=(y*w+x)*4;
        for(int c=0;c<3;c++) p[i+c]=(unsigned char)(fminf(1,rgb[c])*255);
        p[i+3]=255;
    }
    MTLTextureDescriptor *d=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:w height:h mipmapped:NO];
    d.usage=MTLTextureUsageShaderRead;d.storageMode=MTLStorageModeShared;
    id<MTLTexture> texture=[device newTextureWithDescriptor:d];
    [texture replaceRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0 withBytes:data.bytes bytesPerRow:w*4];
    return texture;
}
