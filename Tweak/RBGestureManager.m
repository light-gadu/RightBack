#import "RBGestureManager.h"
#import "RBIndicatorView.h"
#import "RBConfig.h"
#import <WebKit/WebKit.h>
#import <objc/runtime.h>
#import <math.h>

static char kRBRightGestureKey;
static char kRBLeftGestureKey;
static char kRBEdgeKey;

typedef NS_ENUM(NSInteger, RBBackActionKind) {
	RBBackActionNone = 0,
	RBBackActionWebBack,
	RBBackActionPopNav,
	RBBackActionDismissModal,
	RBBackActionCloseApp,
};

@interface RBGestureManager () <UIGestureRecognizerDelegate>
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL closeAppWhenNoBack;
@property (nonatomic, assign) BOOL leftEdgeClosesApp;
@property (nonatomic, assign) BOOL leftEdgeFullBack;
@property (nonatomic, assign) BOOL longSwipeClosesApp;
@property (nonatomic, assign) BOOL disableInLandscape;
@property (nonatomic, assign) BOOL hapticsEnabled;
@property (nonatomic, assign) BOOL showIndicator;
@property (nonatomic, assign) RBPillStyle pillStyle;
@property (nonatomic, assign) CGFloat triggerDistance;
@property (nonatomic, assign) CGFloat edgeWidth;
@property (nonatomic, assign) RBDiagonalTolerance diagonalTolerance;
@property (nonatomic, assign) CGFloat rightMinYPercent;
@property (nonatomic, assign) CGFloat rightMaxYPercent;
@property (nonatomic, assign) CGFloat leftMinYPercent;
@property (nonatomic, assign) CGFloat leftMaxYPercent;
@property (nonatomic, assign) BOOL appExcluded;

@property (nonatomic, strong) RBIndicatorView *rightIndicator;
@property (nonatomic, strong) RBIndicatorView *leftIndicator;
@property (nonatomic, strong) UIImpactFeedbackGenerator *feedback;
@property (nonatomic, assign) BOOL armed;
@property (nonatomic, assign) BOOL longArmed;
@property (nonatomic, assign) RBBackActionKind activeAction;
@property (nonatomic, assign) BOOL rightTouchInZone;
@property (nonatomic, assign) BOOL leftTouchInZone;
@end

@implementation RBGestureManager

+ (instancetype)sharedManager {
	static RBGestureManager *instance = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		instance = [[self alloc] init];
	});
	return instance;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
		[self reloadConfig];
	}
	return self;
}

- (void)reloadConfig {
	self.enabled = [RBConfig enabled];
	self.closeAppWhenNoBack = [RBConfig closeAppWhenNoBack];
	self.leftEdgeClosesApp = [RBConfig leftEdgeClosesApp];
	self.leftEdgeFullBack = [RBConfig leftEdgeFullBack];
	self.longSwipeClosesApp = [RBConfig longSwipeClosesApp];
	self.disableInLandscape = [RBConfig disableInLandscape];
	self.hapticsEnabled = [RBConfig hapticsEnabled];
	self.showIndicator = [RBConfig showIndicator];
	self.pillStyle = [RBConfig pillStyle];
	self.triggerDistance = [RBConfig triggerDistance];
	self.edgeWidth = [RBConfig edgeWidth];
	self.diagonalTolerance = [RBConfig diagonalTolerance];
	self.rightMinYPercent = [RBConfig rightMinYPercent];
	self.rightMaxYPercent = [RBConfig rightMaxYPercent];
	self.leftMinYPercent = [RBConfig leftMinYPercent];
	self.leftMaxYPercent = [RBConfig leftMaxYPercent];
	self.appExcluded = [RBConfig isCurrentAppExcluded];
}

- (UIRectEdge)edgeForRecognizer:(UIGestureRecognizer *)recognizer {
	NSNumber *val = objc_getAssociatedObject(recognizer, &kRBEdgeKey);
	return val ? (UIRectEdge)[val unsignedIntegerValue] : UIRectEdgeNone;
}

- (BOOL)isEligibleWindow:(UIWindow *)window {
	if (!window || ![window isKindOfClass:[UIWindow class]]) {
		return NO;
	}
	if (window.windowLevel != UIWindowLevelNormal) {
		return NO;
	}
	NSString *clsName = NSStringFromClass([window class]) ?: @"";
	if ([clsName containsString:@"TextEffects"] ||
		[clsName containsString:@"Keyboard"] ||
		[clsName containsString:@"StatusBar"] ||
		[clsName containsString:@"Alert"] ||
		[clsName containsString:@"Secure"]) {
		return NO;
	}
	return YES;
}

- (UIPanGestureRecognizer *)newEdgePanForEdge:(UIRectEdge)edge {
	UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleEdgePan:)];
	pan.minimumNumberOfTouches = 1;
	pan.maximumNumberOfTouches = 1;
	pan.delegate = self;
	pan.cancelsTouchesInView = YES;
	objc_setAssociatedObject(pan, &kRBEdgeKey, @(edge), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	return pan;
}

- (void)attachToWindowIfNeeded:(UIWindow *)window {
	if (![self isEligibleWindow:window]) {
		return;
	}

	if (!objc_getAssociatedObject(window, &kRBRightGestureKey)) {
		UIPanGestureRecognizer *rightPan = [self newEdgePanForEdge:UIRectEdgeRight];
		[window addGestureRecognizer:rightPan];
		objc_setAssociatedObject(window, &kRBRightGestureKey, rightPan, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	}

	if (!objc_getAssociatedObject(window, &kRBLeftGestureKey)) {
		UIPanGestureRecognizer *leftPan = [self newEdgePanForEdge:UIRectEdgeLeft];
		[window addGestureRecognizer:leftPan];
		objc_setAssociatedObject(window, &kRBLeftGestureKey, leftPan, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	}
}

#pragma mark - Navigation introspection

- (WKWebView *)findBackCapableWebViewInView:(UIView *)view depth:(int)depth {
	if (!view || view.hidden || view.alpha < 0.01 || depth > 8) {
		return nil;
	}
	if ([view isKindOfClass:[WKWebView class]]) {
		WKWebView *wv = (WKWebView *)view;
		if (wv.canGoBack) {
			return wv;
		}
	}
	for (UIView *subview in [view.subviews reverseObjectEnumerator]) {
		WKWebView *found = [self findBackCapableWebViewInView:subview depth:depth + 1];
		if (found) {
			return found;
		}
	}
	return nil;
}

- (void)resolveActionInWindow:(UIWindow *)window
					 forEdge:(UIRectEdge)edge
					outKind:(RBBackActionKind *)outKind
					 outNav:(UINavigationController **)outNav
				  outModal:(UIViewController **)outModal
					outWeb:(WKWebView **)outWeb {
	if (outKind) *outKind = RBBackActionNone;
	if (outNav) *outNav = nil;
	if (outModal) *outModal = nil;
	if (outWeb) *outWeb = nil;

	UIViewController *root = window.rootViewController;
	if (!root) {
		return;
	}

	UINavigationController *deepestPoppableNav = nil;
	UIViewController *deepestModal = nil;
	UIViewController *current = root;

	for (int depth = 0; depth < 24 && current; depth++) {
		if (current.presentingViewController && !current.isBeingDismissed) {
			deepestModal = current;
		}

		if ([current isKindOfClass:[UINavigationController class]]) {
			UINavigationController *nav = (UINavigationController *)current;
			if (nav.viewControllers.count > 1) {
				deepestPoppableNav = nav;
			}
			if (nav.presentedViewController) {
				current = nav.presentedViewController;
				continue;
			}
			current = nav.topViewController;
			continue;
		}

		if ([current isKindOfClass:[UITabBarController class]]) {
			UITabBarController *tab = (UITabBarController *)current;
			if (tab.presentedViewController) {
				current = tab.presentedViewController;
				continue;
			}
			current = tab.selectedViewController;
			continue;
		}

		if (current.presentedViewController) {
			current = current.presentedViewController;
			continue;
		}

		if ([current isKindOfClass:[UISplitViewController class]]) {
			UISplitViewController *split = (UISplitViewController *)current;
			current = split.viewControllers.lastObject;
			continue;
		}

		break;
	}

	// Left-edge: either full back+close mode OR close-app-only at root (never fights native iOS pop).
	if (edge == UIRectEdgeLeft && !self.leftEdgeFullBack) {
		if (!self.leftEdgeClosesApp || !self.closeAppWhenNoBack) {
			return;
		}
		if (deepestPoppableNav || deepestModal) {
			return;
		}
		WKWebView *wv = [self findBackCapableWebViewInView:current.view depth:0];
		if (wv) {
			return;
		}
		if (outKind) *outKind = RBBackActionCloseApp;
		return;
	}

	// Full back priority: WebView back -> NavigationController pop -> Modal dismiss -> Close app.
	WKWebView *webView = [self findBackCapableWebViewInView:current.view depth:0];
	if (webView) {
		if (outKind) *outKind = RBBackActionWebBack;
		if (outWeb) *outWeb = webView;
		return;
	}

	if (deepestPoppableNav) {
		if (outKind) *outKind = RBBackActionPopNav;
		if (outNav) *outNav = deepestPoppableNav;
		return;
	}

	if (deepestModal) {
		if (outKind) *outKind = RBBackActionDismissModal;
		if (outModal) *outModal = deepestModal;
		return;
	}

	if (self.closeAppWhenNoBack) {
		if (outKind) *outKind = RBBackActionCloseApp;
	}
}

#pragma mark - UIGestureRecognizerDelegate

- (BOOL)isWindowLandscape:(UIWindow *)window {
	return CGRectGetWidth(window.bounds) > CGRectGetHeight(window.bounds);
}

- (BOOL)isYPositionAllowed:(CGFloat)y inWindow:(UIWindow *)window forEdge:(UIRectEdge)edge {
	CGFloat height = CGRectGetHeight(window.bounds);
	if (height <= 0.0) {
		return YES;
	}
	CGFloat pct = (y / height) * 100.0;
	if (edge == UIRectEdgeRight) {
		return pct >= self.rightMinYPercent && pct <= self.rightMaxYPercent;
	}
	if (edge == UIRectEdgeLeft) {
		return pct >= self.leftMinYPercent && pct <= self.leftMaxYPercent;
	}
	return YES;
}

- (CGFloat)horizontalRatioThreshold {
	switch (self.diagonalTolerance) {
		case RBDiagonalStrict:  return 1.40; // ~35 deg
		case RBDiagonalNormal:  return 0.90; // ~48 deg
		case RBDiagonalRelaxed:
		default:                return 0.55; // ~61 deg
	}
}

- (BOOL)isInEdgeZone:(CGPoint)point inWindow:(UIWindow *)window forEdge:(UIRectEdge)edge {
	CGFloat width = CGRectGetWidth(window.bounds);
	CGFloat grab = MAX(14.0, self.edgeWidth);
	if (edge == UIRectEdgeRight) {
		return point.x >= (width - grab) && [self isYPositionAllowed:point.y inWindow:window forEdge:edge];
	}
	if (edge == UIRectEdgeLeft) {
		return point.x <= grab && [self isYPositionAllowed:point.y inWindow:window forEdge:edge];
	}
	return NO;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
	UIRectEdge edge = [self edgeForRecognizer:gestureRecognizer];
	if (edge == UIRectEdgeRight) {
		self.rightTouchInZone = NO;
	} else if (edge == UIRectEdgeLeft) {
		self.leftTouchInZone = NO;
	}

	if (!self.enabled || self.appExcluded) {
		return NO;
	}
	if (edge != UIRectEdgeRight && edge != UIRectEdgeLeft) {
		return NO;
	}
	UIWindow *window = [gestureRecognizer.view isKindOfClass:[UIWindow class]] ? (UIWindow *)gestureRecognizer.view : gestureRecognizer.view.window;
	if (!window || window.hidden) {
		return NO;
	}
	if (self.disableInLandscape && [self isWindowLandscape:window]) {
		return NO;
	}
	if (edge == UIRectEdgeLeft && !self.leftEdgeClosesApp && !self.leftEdgeFullBack) {
		return NO;
	}

	CGPoint point = [touch locationInView:window];
	BOOL inZone = [self isInEdgeZone:point inWindow:window forEdge:edge];
	if (inZone) {
		if (edge == UIRectEdgeRight) self.rightTouchInZone = YES;
		if (edge == UIRectEdgeLeft) self.leftTouchInZone = YES;
	}
	return inZone;
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
	UIRectEdge edge = [self edgeForRecognizer:gestureRecognizer];
	if (!self.enabled || self.appExcluded || ![gestureRecognizer isKindOfClass:[UIPanGestureRecognizer class]]) {
		return NO;
	}
	UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)gestureRecognizer;
	UIWindow *window = [pan.view isKindOfClass:[UIWindow class]] ? (UIWindow *)pan.view : pan.view.window;
	if (!window || window.hidden) {
		return NO;
	}
	if (self.disableInLandscape && [self isWindowLandscape:window]) {
		return NO;
	}
	if (edge == UIRectEdgeLeft && !self.leftEdgeFullBack && (!self.leftEdgeClosesApp || !self.closeAppWhenNoBack)) {
		return NO;
	}

	// Prefer cumulative translation over noisy first-frame velocity; fall back to velocity if translation is tiny.
	CGPoint trans = [pan translationInView:window];
	CGPoint vel = [pan velocityInView:window];
	CGFloat dx = (hypot(trans.x, trans.y) >= 2.0) ? trans.x : vel.x;
	CGFloat dy = (hypot(trans.x, trans.y) >= 2.0) ? trans.y : vel.y;

	CGFloat inward = (edge == UIRectEdgeRight) ? (-dx) : dx;
	if (inward <= 0.0) {
		return NO;
	}

	CGFloat ratio = [self horizontalRatioThreshold];
	if (inward < fabs(dy) * ratio) {
		return NO;
	}

	RBBackActionKind kind = RBBackActionNone;
	[self resolveActionInWindow:window forEdge:edge outKind:&kind outNav:NULL outModal:NULL outWeb:NULL];
	return kind != RBBackActionNone;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
	UIRectEdge edge = [self edgeForRecognizer:gestureRecognizer];
	BOOL activeInZone = (edge == UIRectEdgeRight && self.rightTouchInZone) || (edge == UIRectEdgeLeft && self.leftTouchInZone);
	if (!activeInZone || !self.enabled || self.appExcluded) {
		return NO;
	}
	// Avoid fighting our other edge recognizer.
	if ([self edgeForRecognizer:otherGestureRecognizer] != UIRectEdgeNone) {
		return NO;
	}
	// Let edge swipes take priority over scroll views and horizontal cell swipes inside the edge zone.
	// Vertical scrolls fall straight through as soon as gestureRecognizerShouldBegin: returns NO.
	if ([otherGestureRecognizer isKindOfClass:[UIPanGestureRecognizer class]]) {
		UIView *otherView = otherGestureRecognizer.view;
		if ([otherView isKindOfClass:[UIScrollView class]]) {
			return YES;
		}
		NSString *clsName = NSStringFromClass([otherGestureRecognizer class]) ?: @"";
		if ([clsName containsString:@"Swipe"] || [clsName containsString:@"Pop"] || [clsName containsString:@"Pan"]) {
			return YES;
		}
	}
	return NO;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
	return NO;
}

#pragma mark - Gesture handling

- (RBIndicatorView *)indicatorForEdge:(UIRectEdge)edge {
	if (edge == UIRectEdgeRight) {
		if (!self.rightIndicator) {
			self.rightIndicator = [[RBIndicatorView alloc] initWithEdge:UIRectEdgeRight];
		}
		return self.rightIndicator;
	}
	if (!self.leftIndicator) {
		self.leftIndicator = [[RBIndicatorView alloc] initWithEdge:UIRectEdgeLeft];
	}
	return self.leftIndicator;
}

- (void)clearZoneFlagForEdge:(UIRectEdge)edge {
	if (edge == UIRectEdgeRight) self.rightTouchInZone = NO;
	if (edge == UIRectEdgeLeft) self.leftTouchInZone = NO;
}

- (void)handleEdgePan:(UIPanGestureRecognizer *)pan {
	UIWindow *window = [pan.view isKindOfClass:[UIWindow class]] ? (UIWindow *)pan.view : pan.view.window;
	if (!window) {
		return;
	}

	UIRectEdge edge = [self edgeForRecognizer:pan];
	RBIndicatorView *indicator = [self indicatorForEdge:edge];
	CGPoint translation = [pan translationInView:window];
	CGPoint location = [pan locationInView:window];
	CGFloat inwardDrag = (edge == UIRectEdgeRight) ? (-translation.x) : translation.x;
	CGFloat inwardVelocity = (edge == UIRectEdgeRight) ? (-[pan velocityInView:window].x) : [pan velocityInView:window].x;
	CGFloat threshold = MAX(30.0, self.triggerDistance);
	CGFloat longThreshold = threshold * 2.15;
	CGFloat progress = inwardDrag / threshold;
	BOOL nowArmed = inwardDrag >= threshold;
	BOOL nowLongArmed = self.longSwipeClosesApp && (inwardDrag >= longThreshold);

	if (pan.state == UIGestureRecognizerStateBegan) {
		self.armed = NO;
		self.longArmed = NO;
		RBBackActionKind kind = RBBackActionNone;
		[self resolveActionInWindow:window forEdge:edge outKind:&kind outNav:NULL outModal:NULL outWeb:NULL];
		self.activeAction = kind;
		if (self.hapticsEnabled) {
			[self.feedback prepare];
		}
		if (self.showIndicator && kind != RBBackActionNone) {
			[indicator updateProgress:progress
							yPosition:location.y
						 willCloseApp:(kind == RBBackActionCloseApp || nowLongArmed)
								armed:nowArmed
								style:self.pillStyle
							 inWindow:window];
		}
		return;
	}

	if (pan.state == UIGestureRecognizerStateChanged) {
		if ((nowArmed && !self.armed) || (nowLongArmed && !self.longArmed)) {
			if (self.hapticsEnabled) {
				[self.feedback impactOccurred];
			}
		}
		self.armed = nowArmed;
		self.longArmed = nowLongArmed;
		if (self.showIndicator && self.activeAction != RBBackActionNone) {
			BOOL showClose = (self.activeAction == RBBackActionCloseApp) || nowLongArmed;
			[indicator updateProgress:progress
							yPosition:location.y
						 willCloseApp:showClose
								armed:nowArmed
								style:self.pillStyle
							 inWindow:window];
		}
		return;
	}

	if (pan.state == UIGestureRecognizerStateEnded) {
		[self clearZoneFlagForEdge:edge];
		[indicator dismissAnimated:YES];
		BOOL forceClose = self.longArmed;
		BOOL quickFlick = (inwardDrag >= threshold * 0.45 && inwardVelocity >= 380.0);
		BOOL shouldTrigger = nowArmed || quickFlick;
		self.armed = NO;
		self.longArmed = NO;
		self.activeAction = RBBackActionNone;

		if (forceClose) {
			[self sendAppToHomeScreen];
		} else if (shouldTrigger) {
			[self performBackInWindow:window forEdge:edge];
		}
		return;
	}

	if (pan.state == UIGestureRecognizerStateCancelled || pan.state == UIGestureRecognizerStateFailed) {
		[self clearZoneFlagForEdge:edge];
		self.armed = NO;
		self.longArmed = NO;
		self.activeAction = RBBackActionNone;
		[indicator dismissAnimated:YES];
	}
}

- (void)performBackInWindow:(UIWindow *)window forEdge:(UIRectEdge)edge {
	RBBackActionKind kind = RBBackActionNone;
	UINavigationController *nav = nil;
	UIViewController *modal = nil;
	WKWebView *webView = nil;

	[self resolveActionInWindow:window forEdge:edge outKind:&kind outNav:&nav outModal:&modal outWeb:&webView];

	switch (kind) {
		case RBBackActionWebBack:
			[webView goBack];
			break;
		case RBBackActionPopNav:
			[nav popViewControllerAnimated:YES];
			break;
		case RBBackActionDismissModal:
			[modal dismissViewControllerAnimated:YES completion:nil];
			break;
		case RBBackActionCloseApp:
			[self sendAppToHomeScreen];
			break;
		case RBBackActionNone:
			break;
	}
}

- (void)sendAppToHomeScreen {
	UIApplication *app = [UIApplication sharedApplication];
	SEL suspendSel = NSSelectorFromString(@"suspend");
	if ([app respondsToSelector:suspendSel]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
		[app performSelector:suspendSel];
#pragma clang diagnostic pop
		return;
	}
	[RBConfig postNotification:kRBNotifyGoHome];
}

@end
