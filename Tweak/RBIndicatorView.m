#import "RBIndicatorView.h"

static const CGFloat kRBPillSize = 44.0;
static const CGFloat kRBMaxTravel = 52.0;

@interface RBIndicatorView ()
@property (nonatomic, assign) UIRectEdge edge;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) UIImageView *glyphView;
@property (nonatomic, assign) BOOL currentCloseMode;
@property (nonatomic, assign) BOOL currentArmed;
@property (nonatomic, assign) RBPillStyle currentStyle;
@end

@implementation RBIndicatorView

- (instancetype)initWithEdge:(UIRectEdge)edge {
	self = [super initWithFrame:CGRectMake(0.0, 0.0, kRBPillSize, kRBPillSize)];
	if (self) {
		_edge = edge;
		_currentStyle = -1;
		self.userInteractionEnabled = NO;
		self.layer.cornerRadius = kRBPillSize * 0.5;
		self.clipsToBounds = NO;
		self.alpha = 0.0;

		self.layer.shadowColor = [UIColor blackColor].CGColor;
		self.layer.shadowOpacity = 0.25;
		self.layer.shadowRadius = 10.0;
		self.layer.shadowOffset = CGSizeMake(0.0, 3.0);

		UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark]];
		blur.frame = self.bounds;
		blur.layer.cornerRadius = kRBPillSize * 0.5;
		blur.clipsToBounds = YES;
		[self addSubview:blur];
		self.blurView = blur;

		UIView *tint = [[UIView alloc] initWithFrame:self.bounds];
		tint.layer.cornerRadius = kRBPillSize * 0.5;
		tint.backgroundColor = [UIColor clearColor];
		[blur.contentView addSubview:tint];
		self.tintOverlay = tint;

		UIImageView *glyph = [[UIImageView alloc] initWithFrame:CGRectInset(self.bounds, 11.0, 11.0)];
		glyph.contentMode = UIViewContentModeScaleAspectFit;
		glyph.tintColor = [UIColor whiteColor];
		[blur.contentView addSubview:glyph];
		self.glyphView = glyph;

		[self applyGlyphForCloseMode:NO armed:NO style:RBPillStyleDark];
	}
	return self;
}

- (void)applyGlyphForCloseMode:(BOOL)closeMode armed:(BOOL)armed style:(RBPillStyle)style {
	NSString *symbolName = closeMode
		? @"xmark"
		: (self.edge == UIRectEdgeRight ? @"chevron.left" : @"chevron.right");
	UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightBold];
	self.glyphView.image = [UIImage systemImageNamed:symbolName withConfiguration:cfg];

	if (style == RBPillStyleMinimal) {
		self.blurView.hidden = YES;
		self.layer.shadowOpacity = 0.0;
		if (self.glyphView.superview != self) {
			[self addSubview:self.glyphView];
			self.glyphView.frame = CGRectInset(self.bounds, 9.0, 9.0);
		}
		self.glyphView.tintColor = armed
			? (closeMode ? [UIColor systemRedColor] : [UIColor systemBlueColor])
			: [UIColor labelColor];
		return;
	}

	self.blurView.hidden = NO;
	self.layer.shadowOpacity = 0.25;
	if (self.glyphView.superview != self.blurView.contentView) {
		[self.blurView.contentView addSubview:self.glyphView];
		self.glyphView.frame = CGRectInset(self.bounds, 11.0, 11.0);
	}

	UIBlurEffectStyle blurStyle = (style == RBPillStyleLight)
		? UIBlurEffectStyleSystemChromeMaterialLight
		: UIBlurEffectStyleSystemChromeMaterialDark;
	self.blurView.effect = [UIBlurEffect effectWithStyle:blurStyle];

	if (armed) {
		if (closeMode) {
			self.tintOverlay.backgroundColor = [UIColor colorWithRed:0.93 green:0.24 blue:0.22 alpha:0.90];
			self.glyphView.tintColor = [UIColor whiteColor];
		} else if (style == RBPillStyleBlue) {
			self.tintOverlay.backgroundColor = [UIColor colorWithRed:0.10 green:0.47 blue:0.96 alpha:0.92];
			self.glyphView.tintColor = [UIColor whiteColor];
		} else if (style == RBPillStyleLight) {
			self.tintOverlay.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.16];
			self.glyphView.tintColor = [UIColor blackColor];
		} else {
			self.tintOverlay.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.24];
			self.glyphView.tintColor = [UIColor whiteColor];
		}
	} else {
		self.tintOverlay.backgroundColor = (style == RBPillStyleBlue)
			? [UIColor colorWithRed:0.10 green:0.47 blue:0.96 alpha:0.28]
			: [UIColor clearColor];
		self.glyphView.tintColor = (style == RBPillStyleLight)
			? [UIColor colorWithWhite:0.1 alpha:0.85]
			: [UIColor colorWithWhite:1.0 alpha:0.85];
	}
}

- (void)updateProgress:(CGFloat)progress
			 yPosition:(CGFloat)yPosition
		  willCloseApp:(BOOL)willCloseApp
				 armed:(BOOL)armed
				 style:(RBPillStyle)style
			  inWindow:(UIWindow *)window {
	if (!window) {
		return;
	}
	if (self.superview != window) {
		[window addSubview:self];
	}
	[window bringSubviewToFront:self];

	CGFloat clamped = MAX(0.0, MIN(1.35, progress));
	CGFloat travel = MIN(kRBMaxTravel, clamped * 44.0);
	CGFloat boundsW = CGRectGetWidth(window.bounds);
	CGFloat boundsH = CGRectGetHeight(window.bounds);
	CGFloat minY = window.safeAreaInsets.top + 28.0;
	CGFloat maxY = MAX(minY, boundsH - window.safeAreaInsets.bottom - 28.0);
	CGFloat clampedY = MAX(minY, MIN(maxY, yPosition));

	CGFloat centerX = (self.edge == UIRectEdgeRight)
		? (boundsW + kRBPillSize * 0.5 - travel)
		: (-kRBPillSize * 0.5 + travel);

	if (willCloseApp != self.currentCloseMode || armed != self.currentArmed || style != self.currentStyle) {
		self.currentCloseMode = willCloseApp;
		self.currentArmed = armed;
		self.currentStyle = style;
		[UIView animateWithDuration:0.12 delay:0.0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
			[self applyGlyphForCloseMode:willCloseApp armed:armed style:style];
		} completion:nil];
	}

	self.center = CGPointMake(centerX, clampedY);
	CGFloat scale = armed ? 1.12 : (0.80 + 0.25 * MIN(1.0, clamped));
	self.transform = CGAffineTransformMakeScale(scale, scale);
	self.alpha = MIN(1.0, 0.25 + clamped * 0.9);
}

- (void)dismissAnimated:(BOOL)animated {
	if (!self.superview) {
		return;
	}
	CGFloat boundsW = CGRectGetWidth(self.superview.bounds);
	CGFloat offscreenX = (self.edge == UIRectEdgeRight)
		? (boundsW + kRBPillSize * 0.75)
		: (-kRBPillSize * 0.75);
	CGPoint target = CGPointMake(offscreenX, self.center.y);

	void (^cleanup)(BOOL) = ^(BOOL finished) {
		[self removeFromSuperview];
		self.alpha = 0.0;
		self.transform = CGAffineTransformIdentity;
		self.currentArmed = NO;
		self.currentCloseMode = NO;
	};

	if (!animated) {
		cleanup(YES);
		return;
	}

	[UIView animateWithDuration:0.20 delay:0.0 usingSpringWithDamping:0.85 initialSpringVelocity:0.4 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
		self.center = target;
		self.alpha = 0.0;
		self.transform = CGAffineTransformMakeScale(0.75, 0.75);
	} completion:cleanup];
}

+ (void)showZonePreviewInWindow:(UIWindow *)window {
	if (!window) {
		return;
	}
	CGFloat w = CGRectGetWidth(window.bounds);
	CGFloat h = CGRectGetHeight(window.bounds);
	CGFloat barW = MAX(14.0, [RBConfig edgeWidth]);

	CGFloat rTop = h * ([RBConfig rightMinYPercent] / 100.0);
	CGFloat rBot = h * ([RBConfig rightMaxYPercent] / 100.0);
	UIView *rightBar = [[UIView alloc] initWithFrame:CGRectMake(w - barW, rTop, barW, MAX(12.0, rBot - rTop))];
	rightBar.backgroundColor = [[UIColor systemBlueColor] colorWithAlphaComponent:0.42];
	rightBar.layer.cornerRadius = 6.0;
	rightBar.layer.borderWidth = 1.5;
	rightBar.layer.borderColor = [[UIColor systemBlueColor] colorWithAlphaComponent:0.85].CGColor;
	rightBar.userInteractionEnabled = NO;
	rightBar.alpha = 0.0;
	[window addSubview:rightBar];

	BOOL showLeft = [RBConfig leftEdgeClosesApp] || [RBConfig leftEdgeFullBack];
	UIView *leftBar = nil;
	if (showLeft) {
		CGFloat lTop = h * ([RBConfig leftMinYPercent] / 100.0);
		CGFloat lBot = h * ([RBConfig leftMaxYPercent] / 100.0);
		leftBar = [[UIView alloc] initWithFrame:CGRectMake(0.0, lTop, barW, MAX(12.0, lBot - lTop))];
		leftBar.backgroundColor = [[UIColor systemTealColor] colorWithAlphaComponent:0.42];
		leftBar.layer.cornerRadius = 6.0;
		leftBar.layer.borderWidth = 1.5;
		leftBar.layer.borderColor = [[UIColor systemTealColor] colorWithAlphaComponent:0.85].CGColor;
		leftBar.userInteractionEnabled = NO;
		leftBar.alpha = 0.0;
		[window addSubview:leftBar];
	}

	[UIView animateWithDuration:0.20 animations:^{
		rightBar.alpha = 1.0;
		leftBar.alpha = 1.0;
	} completion:^(BOOL finished) {
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
			[UIView animateWithDuration:0.25 animations:^{
				rightBar.alpha = 0.0;
				leftBar.alpha = 0.0;
			} completion:^(BOOL done) {
				[rightBar removeFromSuperview];
				[leftBar removeFromSuperview];
			}];
		});
	}];
}

@end
