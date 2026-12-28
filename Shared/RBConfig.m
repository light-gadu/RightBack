#import "RBConfig.h"
#import <CoreFoundation/CoreFoundation.h>

NSString *const kRBPrefsDomain = @"com.light.rightback";
NSString *const kRBNotifyPrefsChanged = @"com.light.rightback/prefsChanged";
NSString *const kRBNotifyGoHome = @"com.light.rightback/goHome";
NSString *const kRBNotifyPreviewZones = @"com.light.rightback/previewZones";

NSString *const kRBKeyEnabled = @"Enabled";
NSString *const kRBKeyCloseAppWhenNoBack = @"CloseAppWhenNoBack";
NSString *const kRBKeyLeftEdgeClosesApp = @"LeftEdgeClosesApp";
NSString *const kRBKeyLeftEdgeFullBack = @"LeftEdgeFullBack";
NSString *const kRBKeyLongSwipeClosesApp = @"LongSwipeClosesApp";
NSString *const kRBKeyDisableInLandscape = @"DisableInLandscape";
NSString *const kRBKeyHapticsEnabled = @"HapticsEnabled";
NSString *const kRBKeyShowIndicator = @"ShowIndicator";
NSString *const kRBKeyPillStyle = @"PillStyle";
NSString *const kRBKeyTriggerDistance = @"TriggerDistance";
NSString *const kRBKeyEdgeWidth = @"EdgeWidth";
NSString *const kRBKeyDiagonalTolerance = @"DiagonalTolerance";
NSString *const kRBKeyRightMinY = @"RightMinYPercent";
NSString *const kRBKeyRightMaxY = @"RightMaxYPercent";
NSString *const kRBKeyLeftMinY = @"LeftMinYPercent";
NSString *const kRBKeyLeftMaxY = @"LeftMaxYPercent";
NSString *const kRBKeyExcludedApps = @"ExcludedApps";

static id RBCopyPref(NSString *key) {
	CFStringRef domain = (__bridge CFStringRef)kRBPrefsDomain;
	CFPreferencesAppSynchronize(domain);
	CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key, domain);
	return value ? CFBridgingRelease(value) : nil;
}

static void RBSetPref(NSString *key, id value) {
	CFStringRef domain = (__bridge CFStringRef)kRBPrefsDomain;
	if (value) {
		CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, domain);
	} else {
		CFPreferencesSetAppValue((__bridge CFStringRef)key, NULL, domain);
	}
	CFPreferencesAppSynchronize(domain);
}

static CGFloat RBPercentForKey(NSString *key, CGFloat fallback) {
	id value = RBCopyPref(key);
	if ([value respondsToSelector:@selector(doubleValue)]) {
		CGFloat pct = (CGFloat)[value doubleValue];
		return MAX(0.0, MIN(100.0, pct));
	}
	return fallback;
}

@implementation RBConfig

+ (BOOL)boolForKey:(NSString *)key defaultValue:(BOOL)defaultValue {
	id value = RBCopyPref(key);
	if ([value respondsToSelector:@selector(boolValue)]) {
		return [value boolValue];
	}
	return defaultValue;
}

+ (void)setBool:(BOOL)value forKey:(NSString *)key {
	RBSetPref(key, @(value));
	[self postNotification:kRBNotifyPrefsChanged];
}

+ (void)setFloat:(CGFloat)value forKey:(NSString *)key {
	RBSetPref(key, @(value));
	[self postNotification:kRBNotifyPrefsChanged];
}

+ (BOOL)enabled {
	return [self boolForKey:kRBKeyEnabled defaultValue:YES];
}

+ (BOOL)closeAppWhenNoBack {
	return [self boolForKey:kRBKeyCloseAppWhenNoBack defaultValue:YES];
}

+ (BOOL)leftEdgeClosesApp {
	return [self boolForKey:kRBKeyLeftEdgeClosesApp defaultValue:NO];
}

+ (BOOL)leftEdgeFullBack {
	return [self boolForKey:kRBKeyLeftEdgeFullBack defaultValue:NO];
}

+ (BOOL)longSwipeClosesApp {
	return [self boolForKey:kRBKeyLongSwipeClosesApp defaultValue:NO];
}

+ (BOOL)disableInLandscape {
	return [self boolForKey:kRBKeyDisableInLandscape defaultValue:YES];
}

+ (BOOL)hapticsEnabled {
	return [self boolForKey:kRBKeyHapticsEnabled defaultValue:YES];
}

+ (BOOL)showIndicator {
	return [self boolForKey:kRBKeyShowIndicator defaultValue:YES];
}

+ (RBPillStyle)pillStyle {
	id value = RBCopyPref(kRBKeyPillStyle);
	if ([value respondsToSelector:@selector(integerValue)]) {
		NSInteger raw = [value integerValue];
		if (raw >= RBPillStyleDark && raw <= RBPillStyleMinimal) {
			return (RBPillStyle)raw;
		}
	}
	return RBPillStyleDark;
}

+ (CGFloat)triggerDistance {
	id value = RBCopyPref(kRBKeyTriggerDistance);
	if ([value respondsToSelector:@selector(doubleValue)]) {
		CGFloat dist = (CGFloat)[value doubleValue];
		if (dist >= 30.0 && dist <= 140.0) {
			return dist;
		}
	}
	return 60.0;
}

+ (CGFloat)edgeWidth {
	id value = RBCopyPref(kRBKeyEdgeWidth);
	if ([value respondsToSelector:@selector(doubleValue)]) {
		CGFloat w = (CGFloat)[value doubleValue];
		if (w >= 14.0 && w <= 56.0) {
			return w;
		}
	}
	return 28.0;
}

+ (RBDiagonalTolerance)diagonalTolerance {
	id value = RBCopyPref(kRBKeyDiagonalTolerance);
	if ([value respondsToSelector:@selector(integerValue)]) {
		NSInteger raw = [value integerValue];
		if (raw >= RBDiagonalStrict && raw <= RBDiagonalRelaxed) {
			return (RBDiagonalTolerance)raw;
		}
	}
	return RBDiagonalRelaxed;
}

+ (CGFloat)rightMinYPercent {
	CGFloat minY = RBPercentForKey(kRBKeyRightMinY, 0.0);
	CGFloat maxY = RBPercentForKey(kRBKeyRightMaxY, 100.0);
	return (minY <= maxY) ? minY : maxY;
}

+ (CGFloat)rightMaxYPercent {
	CGFloat minY = RBPercentForKey(kRBKeyRightMinY, 0.0);
	CGFloat maxY = RBPercentForKey(kRBKeyRightMaxY, 100.0);
	CGFloat hi = (minY <= maxY) ? maxY : minY;
	CGFloat lo = (minY <= maxY) ? minY : maxY;
	return MAX(hi, MIN(100.0, lo + 5.0));
}

+ (CGFloat)leftMinYPercent {
	CGFloat minY = RBPercentForKey(kRBKeyLeftMinY, 0.0);
	CGFloat maxY = RBPercentForKey(kRBKeyLeftMaxY, 100.0);
	return (minY <= maxY) ? minY : maxY;
}

+ (CGFloat)leftMaxYPercent {
	CGFloat minY = RBPercentForKey(kRBKeyLeftMinY, 0.0);
	CGFloat maxY = RBPercentForKey(kRBKeyLeftMaxY, 100.0);
	CGFloat hi = (minY <= maxY) ? maxY : minY;
	CGFloat lo = (minY <= maxY) ? minY : maxY;
	return MAX(hi, MIN(100.0, lo + 5.0));
}

+ (NSArray<NSString *> *)excludedApps {
	id value = RBCopyPref(kRBKeyExcludedApps);
	if (![value isKindOfClass:[NSArray class]]) {
		return @[];
	}
	NSMutableArray<NSString *> *result = [NSMutableArray array];
	for (id item in (NSArray *)value) {
		if ([item isKindOfClass:[NSString class]] && [(NSString *)item length] > 0) {
			[result addObject:item];
		}
	}
	return [result copy];
}

+ (NSSet<NSString *> *)excludedAppsSet {
	return [NSSet setWithArray:[self excludedApps]];
}

+ (BOOL)isCurrentAppExcluded {
	NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
	if (bundleID.length == 0) {
		return NO;
	}
	return [[self excludedAppsSet] containsObject:bundleID];
}

+ (void)setExcludedApps:(NSArray<NSString *> *)bundleIDs {
	NSMutableArray<NSString *> *clean = [NSMutableArray array];
	NSMutableSet<NSString *> *seen = [NSMutableSet set];
	for (NSString *bid in bundleIDs) {
		if ([bid isKindOfClass:[NSString class]] && bid.length > 0 && ![seen containsObject:bid]) {
			[seen addObject:bid];
			[clean addObject:bid];
		}
	}
	RBSetPref(kRBKeyExcludedApps, clean);
	[self postNotification:kRBNotifyPrefsChanged];
}

+ (void)postNotification:(NSString *)name {
	if (name.length == 0) {
		return;
	}
	CFNotificationCenterPostNotification(
		CFNotificationCenterGetDarwinNotifyCenter(),
		(__bridge CFStringRef)name,
		NULL,
		NULL,
		true
	);
}

@end
