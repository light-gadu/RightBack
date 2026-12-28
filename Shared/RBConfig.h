#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

extern NSString *const kRBPrefsDomain;
extern NSString *const kRBNotifyPrefsChanged;
extern NSString *const kRBNotifyGoHome;
extern NSString *const kRBNotifyPreviewZones;

extern NSString *const kRBKeyEnabled;
extern NSString *const kRBKeyCloseAppWhenNoBack;
extern NSString *const kRBKeyLeftEdgeClosesApp;
extern NSString *const kRBKeyLeftEdgeFullBack;
extern NSString *const kRBKeyLongSwipeClosesApp;
extern NSString *const kRBKeyDisableInLandscape;
extern NSString *const kRBKeyHapticsEnabled;
extern NSString *const kRBKeyShowIndicator;
extern NSString *const kRBKeyPillStyle;
extern NSString *const kRBKeyTriggerDistance;
extern NSString *const kRBKeyEdgeWidth;
extern NSString *const kRBKeyDiagonalTolerance;
extern NSString *const kRBKeyRightMinY;
extern NSString *const kRBKeyRightMaxY;
extern NSString *const kRBKeyLeftMinY;
extern NSString *const kRBKeyLeftMaxY;
extern NSString *const kRBKeyExcludedApps;

typedef NS_ENUM(NSInteger, RBPillStyle) {
	RBPillStyleDark = 0,
	RBPillStyleLight = 1,
	RBPillStyleBlue = 2,
	RBPillStyleMinimal = 3,
};

typedef NS_ENUM(NSInteger, RBDiagonalTolerance) {
	RBDiagonalStrict = 0,
	RBDiagonalNormal = 1,
	RBDiagonalRelaxed = 2,
};

@interface RBConfig : NSObject

+ (BOOL)enabled;
+ (BOOL)closeAppWhenNoBack;
+ (BOOL)leftEdgeClosesApp;
+ (BOOL)leftEdgeFullBack;
+ (BOOL)longSwipeClosesApp;
+ (BOOL)disableInLandscape;
+ (BOOL)hapticsEnabled;
+ (BOOL)showIndicator;
+ (RBPillStyle)pillStyle;
+ (CGFloat)triggerDistance;
+ (CGFloat)edgeWidth;
+ (RBDiagonalTolerance)diagonalTolerance;
+ (CGFloat)rightMinYPercent;
+ (CGFloat)rightMaxYPercent;
+ (CGFloat)leftMinYPercent;
+ (CGFloat)leftMaxYPercent;
+ (NSArray<NSString *> *)excludedApps;
+ (NSSet<NSString *> *)excludedAppsSet;
+ (BOOL)isCurrentAppExcluded;

+ (void)setBool:(BOOL)value forKey:(NSString *)key;
+ (void)setFloat:(CGFloat)value forKey:(NSString *)key;
+ (void)setExcludedApps:(NSArray<NSString *> *)bundleIDs;
+ (void)postNotification:(NSString *)name;

@end
