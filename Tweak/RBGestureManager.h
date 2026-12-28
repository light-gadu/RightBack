#import <UIKit/UIKit.h>

@interface RBGestureManager : NSObject

+ (instancetype)sharedManager;
- (void)reloadConfig;
- (void)attachToWindowIfNeeded:(UIWindow *)window;

@end
