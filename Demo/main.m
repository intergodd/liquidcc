#import <UIKit/UIKit.h>
#import <math.h>
#import "../Engine/GlassView.h"
#import "../Engine/GlassRenderer.h"
#import "../Engine/TextureManager.h"
@interface LCDemoController : UIViewController
@property(nonatomic,strong) UIView *stage;
@property(nonatomic,strong) MTKView *metal;
@property(nonatomic,strong) LCGlassRenderer *renderer;
@property(nonatomic,strong) NSMutableArray<LCGlassView *> *fallbacks;
@property(nonatomic) LCGlassUniforms scene;
@property(nonatomic) LCProfile profile;
@property(nonatomic) BOOL memoryPressure;
@property(nonatomic) BOOL lensEnabled;
@end
@implementation LCDemoController
- (BOOL)prefersStatusBarHidden { return YES; }
- (UIButton *)button:(NSString *)symbol label:(NSString *)label frame:(CGRect)frame {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.frame=frame;
    [b setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    b.tintColor=UIColor.whiteColor;b.accessibilityLabel=label;
    [b setPreferredSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:26 weight:UIImageSymbolWeightMedium] forImageInState:UIControlStateNormal];
    [b addTarget:self action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.stage addSubview:b];return b;
}
- (void)viewDidLoad {
    [super viewDidLoad];self.profile=LCBalanced;self.lensEnabled=YES;
    self.stage=[[UIView alloc] initWithFrame:CGRectMake(0,0,414,896)];
    self.stage.backgroundColor=[UIColor colorWithRed:.1 green:.22 blue:.24 alpha:1];[self.view addSubview:self.stage];
    self.metal=[[MTKView alloc] initWithFrame:self.stage.bounds];self.metal.userInteractionEnabled=NO;[self.stage addSubview:self.metal];
    NSError *error=nil;
    NSURL *url=[NSBundle.mainBundle URLForResource:@"GlassShaders" withExtension:@"metal"];
    self.renderer=url ? [[LCGlassRenderer alloc] initWithView:self.metal shaderURL:url error:&error] : nil;
    if(self.renderer) {
        NSURL *art=[NSBundle.mainBundle URLForResource:@"Spectrum" withExtension:@"png"];
        MTKTextureLoader *loader=[[MTKTextureLoader alloc] initWithDevice:self.renderer.device];
        id<MTLTexture> texture=art ? [loader newTextureWithContentsOfURL:art options:@{MTKTextureLoaderOptionSRGB:@NO} error:nil] : nil;
        if(!texture) texture=LCCreateCalibrationTexture(self.renderer.device);
        if(!texture || ![self.renderer setBackgroundTexture:texture]) { [self.renderer invalidate];self.renderer=nil; }
    }
    const float boxes[][5]={{46,156,154,154,30},{214,156,154,154,30},{46,325,70,70,35},{130,325,70,70,35},{46,409,70,70,35},{130,409,70,70,35},{214,325,70,154,26},{298,325,70,154,26},{46,493,154,70,26},{214,493,70,70,35},{298,493,70,70,35},{46,577,70,70,35},{130,577,70,154,26},{214,577,70,70,35},{298,577,70,70,35},{46,661,70,70,35},{214,661,154,70,26},{46,745,70,70,35}};
    LCGlassUniforms u={0};u.geometry=(vector_float4){18,-80,80,1};self.fallbacks=[NSMutableArray new];
    for(int i=0;i<18;i++){
        u.boxes[i]=(vector_float4){boxes[i][0],boxes[i][1],boxes[i][2],boxes[i][3]};u.radii[i].x=boxes[i][4];
        LCGlassView *v=[[LCGlassView alloc] initWithFrame:CGRectMake(boxes[i][0],boxes[i][1],boxes[i][2],boxes[i][3])];
        v.radius=boxes[i][4];[self.stage addSubview:v];[self.fallbacks addObject:v];
    }self.scene=u;
    UILabel *status=[[UILabel alloc] initWithFrame:CGRectMake(48,102,320,28)];status.text=@"▮▮▮ WIN  ◉                 ◔  43 % ▰";status.textColor=UIColor.whiteColor;status.font=[UIFont systemFontOfSize:15];[self.stage addSubview:status];
    UIButton *settings=[self button:@"plus" label:@"Настройки стенда" frame:CGRectMake(42,25,30,30)];
    [settings removeTarget:self action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside];[settings addTarget:self action:@selector(settings:) forControlEvents:UIControlEventTouchUpInside];
    [self button:@"power" label:@"Демонстрационная кнопка питания" frame:CGRectMake(342,25,30,30)];
    NSArray *symbols=@[@"airplane",@"airdrop",@"wifi",@"antenna.radiowaves.left.and.right",@"bluetooth",@"link",@"globe"];
    const CGRect connection[]={{56,167,59,59},{130,167,59,59},{56,239,59,59},{127,237,26,26},{163,237,26,26},{127,273,26,26},{163,273,26,26}};
    for(int i=0;i<7;i++){UIButton *b=[self button:symbols[i] label:symbols[i] frame:connection[i]];b.backgroundColor=[UIColor colorWithWhite:1 alpha:.12];b.layer.cornerRadius=connection[i].size.width/2;}
    [self button:@"play.fill" label:@"Демонстрационное воспроизведение" frame:CGRectMake(266,260,50,40)];
    UILabel *media=[[UILabel alloc] initWithFrame:CGRectMake(227,225,129,25)];media.text=@"Нет воспроизведения";media.textColor=UIColor.whiteColor;media.font=[UIFont systemFontOfSize:12];[self.stage addSubview:media];
    NSArray *single=@[@"lock.rotation",@"rectangle.on.rectangle",@"flashlight.on.fill",@"camera.fill",@"sun.max.fill",@"speaker.wave.2.fill",@"moon.fill",@"battery.25",@"record.circle",@"waveform",@"textformat.size",@"qrcode.viewfinder",@"rectangle.lefthalf.filled",@"sparkles",@"square.3.layers.3d",@"airplane"];
    for(int i=2;i<18;i++){
        CGRect f=CGRectMake(boxes[i][0],boxes[i][1],boxes[i][2],boxes[i][3]);
        if(i==6||i==7||i==12){
            UISlider *s=[[UISlider alloc] initWithFrame:CGRectMake(0,0,110,30)];s.center=CGPointMake(CGRectGetMidX(f),CGRectGetMidY(f));s.transform=CGAffineTransformMakeRotation(-M_PI_2);s.value=.4;s.accessibilityLabel=i==6?@"Яркость (тест)":i==7?@"Громкость (тест)":@"Размер текста (тест)";[self.stage addSubview:s];
        }else [self button:single[i-2] label:single[i-2] frame:f];
    }
    UILabel *note=[[UILabel alloc] initWithFrame:CGRectMake(35,832,345,40)];note.text=self.renderer?@"Стенд · искусственный фон · не Control Center":@"Metal недоступен · базовый материал UIKit";note.textAlignment=NSTextAlignmentCenter;note.textColor=UIColor.whiteColor;note.font=[UIFont systemFontOfSize:11];[self.stage addSubview:note];
    NSNotificationCenter *n=NSNotificationCenter.defaultCenter;
    for(NSString *name in @[NSProcessInfoPowerStateDidChangeNotification,NSProcessInfoThermalStateDidChangeNotification,UIAccessibilityReduceTransparencyStatusDidChangeNotification,UIApplicationDidReceiveMemoryWarningNotification,UIApplicationDidBecomeActiveNotification]) [n addObserver:self selector:@selector(environment:) name:name object:nil];
    [self applyProfile];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];CGFloat scale=MIN(self.view.bounds.size.width/414,self.view.bounds.size.height/896);
    self.stage.transform=CGAffineTransformMakeScale(scale,scale);self.stage.center=CGPointMake(CGRectGetMidX(self.view.bounds),CGRectGetMidY(self.view.bounds));
}
- (void)viewDidAppear:(BOOL)animated { [super viewDidAppear:animated];[self.metal setNeedsDisplay]; }
- (void)environment:(NSNotification *)note {dispatch_async(dispatch_get_main_queue(),^{if([note.name isEqualToString:UIApplicationDidReceiveMemoryWarningNotification])self.memoryPressure=YES;[self applyProfile];});}
- (void)applyProfile {
    LCBudget b=LCBudgetFor(self.profile,NSProcessInfo.processInfo.lowPowerModeEnabled,NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious,self.memoryPressure);
    LCGlassUniforms u=self.scene;u.material=(vector_float4){b.refraction&&self.lensEnabled?1.f:0,.94f,fminf(.78f,b.highlight*2.8f),b.aberration?2:b.refraction?1:0};self.renderer.uniforms=u;
    BOOL solid=UIAccessibilityIsReduceTransparencyEnabled();self.metal.hidden=solid||!self.renderer;
    for(LCGlassView *v in self.fallbacks){v.hidden=!self.metal.hidden;v.profile=self.profile;[v refreshMaterial];}
    [self.metal setNeedsDisplay];
}
- (void)tapped:(UIButton *)b {
    b.selected=!b.selected;b.tintColor=b.selected?[UIColor colorWithRed:.4 green:.8 blue:1 alpha:1]:UIColor.whiteColor;
    if(!UIAccessibilityIsReduceMotionEnabled()){
        [UIView animateWithDuration:.1 animations:^{b.transform=CGAffineTransformMakeScale(.94,.94);} completion:^(BOOL done){[UIView animateWithDuration:.35 delay:0 usingSpringWithDamping:.7 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{b.transform=CGAffineTransformIdentity;} completion:nil];}];
    }
}
- (void)settings:(UIButton *)sender {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"LiquidCC · стенд" message:@"Системные действия не выполняются" preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray *names=@[@"Eco",@"Balanced",@"Ultra"];
    for(int i=0;i<3;i++)[a addAction:[UIAlertAction actionWithTitle:names[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){self.profile=(LCProfile)i;[self applyProfile];}]];
    [a addAction:[UIAlertAction actionWithTitle:self.lensEnabled?@"Отключить линзу":@"Включить линзу" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){self.lensEnabled=!self.lensEnabled;[self applyProfile];}]];
    [a addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    a.popoverPresentationController.sourceView=sender;a.popoverPresentationController.sourceRect=sender.bounds;[self presentViewController:a animated:YES completion:nil];
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self];[self.renderer invalidate]; }
@end
@interface LCAppDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation LCAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];self.window.rootViewController=[LCDemoController new];[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass(LCAppDelegate.class));}}
