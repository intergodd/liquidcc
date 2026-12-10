#import <UIKit/UIKit.h>
#import "../Performance/Profile.h"
// Decorative sibling BELOW controls. Does not read background pixels or intercept touches.
@interface LCGlassView : UIView
@property(nonatomic) LCProfile profile;
@property(nonatomic) CGFloat opacity;
@property(nonatomic) CGFloat highlight;
@property(nonatomic) CGFloat radius;
- (void)refreshMaterial;
@end
