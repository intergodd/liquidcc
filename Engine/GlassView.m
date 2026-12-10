#import "GlassView.h"
@interface LCGlassView ()
@property(nonatomic,strong) UIVisualEffectView *blurView;
@property(nonatomic,strong) CAGradientLayer *sheen;
@property(nonatomic,strong) CAShapeLayer *rim;
@end
@implementation LCGlassView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.isAccessibilityElement = NO;
        _profile = LCBalanced; _opacity = .18; _highlight = .3; _radius = 28;
        _blurView = [[UIVisualEffectView alloc] initWithEffect:nil];
        [self addSubview:_blurView];
        _sheen = [CAGradientLayer layer];
        _sheen.startPoint = CGPointMake(0,0); _sheen.endPoint = CGPointMake(1,1);
        [_blurView.contentView.layer addSublayer:_sheen];
        _rim = [CAShapeLayer layer]; _rim.fillColor = UIColor.clearColor.CGColor;
        _rim.lineWidth = 1; [self.layer addSublayer:_rim];
        NSNotificationCenter *n = NSNotificationCenter.defaultCenter;
        for (NSString *name in @[UIAccessibilityReduceTransparencyStatusDidChangeNotification,
            UIAccessibilityDarkerSystemColorsStatusDidChangeNotification,
            NSProcessInfoPowerStateDidChangeNotification, NSProcessInfoThermalStateDidChangeNotification,
            UIApplicationDidReceiveMemoryWarningNotification]) {
            [n addObserver:self selector:@selector(environmentChanged:) name:name object:nil];
        }
        [self refreshMaterial];
    }
    return self;
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)environmentChanged:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([note.name isEqualToString:UIApplicationDidReceiveMemoryWarningNotification]) self.profile = LCEco;
        [self refreshMaterial];
    });
}
- (void)refreshMaterial {
    NSAssert(NSThread.isMainThread, @"UIKit must run on main thread");
    NSProcessInfo *info = NSProcessInfo.processInfo;
    LCBudget budget = LCBudgetFor(self.profile, info.lowPowerModeEnabled,
        info.thermalState >= NSProcessInfoThermalStateSerious, false);
    BOOL solid = UIAccessibilityIsReduceTransparencyEnabled();
    UIBlurEffectStyle style = budget.blur <= 8 ? UIBlurEffectStyleSystemUltraThinMaterial :
        (budget.blur <= 18 ? UIBlurEffectStyleSystemThinMaterial : UIBlurEffectStyleSystemMaterial);
    // UIKit has no public blur-radius control; select a documented material instead.
    self.blurView.effect = solid ? nil : [UIBlurEffect effectWithStyle:style];
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    CGFloat alpha = MIN(.65, MAX(.08, self.opacity));
    if (UIAccessibilityDarkerSystemColorsEnabled()) alpha = MAX(alpha, .5);
    self.blurView.contentView.backgroundColor = solid ? UIColor.secondarySystemBackgroundColor :
        [[UIColor colorWithWhite:dark ? .08 : .9 alpha:1] colorWithAlphaComponent:alpha];
    CGFloat shine = MIN(budget.highlight, MAX(0, self.highlight));
    self.sheen.colors = @[(id)[UIColor colorWithWhite:1 alpha:shine].CGColor,
        (id)[UIColor colorWithWhite:1 alpha:0].CGColor];
    self.rim.strokeColor = [UIColor colorWithWhite:1 alpha:shine].CGColor;
    [self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat radius = MIN(MAX(0,self.radius), MIN(self.bounds.size.width,self.bounds.size.height)/2);
    self.blurView.frame = self.bounds; self.blurView.clipsToBounds = YES;
    self.blurView.layer.cornerRadius = radius; self.blurView.layer.cornerCurve = kCACornerCurveContinuous;
    self.sheen.frame = self.bounds; self.rim.frame = self.bounds;
    self.rim.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds,.5,.5)
        cornerRadius:radius].CGPath;
    self.layer.shadowColor = UIColor.blackColor.CGColor; self.layer.shadowOpacity = .12;
    self.layer.shadowRadius = 12; self.layer.shadowOffset = CGSizeMake(0,6);
    self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
}
- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous]; [self refreshMaterial];
}
@end
