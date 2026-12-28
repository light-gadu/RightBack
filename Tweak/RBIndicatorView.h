#import <UIKit/UIKit.h>
#import "RBConfig.h"

@interface RBIndicatorView : UIView

- (instancetype)initWithEdge:(UIRectEdge)edge;
- (void)updateProgress:(CGFloat)progress
			 yPosition:(CGFloat)yPosition
		  willCloseApp:(BOOL)willCloseApp
				 armed:(BOOL)armed
				 style:(RBPillStyle)style
			  inWindow:(UIWindow *)window;
- (void)dismissAnimated:(BOOL)animated;

+ (void)showZonePreviewInWindow:(UIWindow *)window;

@end
