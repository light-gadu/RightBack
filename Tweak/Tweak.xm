#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "RBConfig.h"
#import "RBGestureManager.h"
#import "RBIndicatorView.h"

static void RBPrefsChanged(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
	dispatch_async(dispatch_get_main_queue(), ^{
		[[RBGestureManager sharedManager] reloadConfig];
	});
}

static void RBPreviewZones(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
	dispatch_async(dispatch_get_main_queue(), ^{
		[[RBGestureManager sharedManager] reloadConfig];
		UIWindow *target = nil;
		for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
			if (![scene isKindOfClass:[UIWindowScene class]]) {
				continue;
			}
			UIWindowScene *ws = (UIWindowScene *)scene;
			if (ws.activationState == UISceneActivationStateForegroundActive) {
				for (UIWindow *win in ws.windows) {
					if (win.isKeyWindow && win.windowLevel == UIWindowLevelNormal) {
						target = win;
						break;
					}
				}
			}
			if (target) break;
		}
		if (target) {
			[RBIndicatorView showZonePreviewInWindow:target];
		}
	});
}

static void RBGoHomeCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
	dispatch_async(dispatch_get_main_queue(), ^{
		UIApplication *app = [UIApplication sharedApplication];
		SEL simHome = NSSelectorFromString(@"_simulateHomeButtonPress");
		if ([app respondsToSelector:simHome]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
			[app performSelector:simHome];
#pragma clang diagnostic pop
			return;
		}
		Class uiControllerClass = NSClassFromString(@"SBUIController");
		SEL sharedSel = NSSelectorFromString(@"sharedInstance");
		SEL handleSel = NSSelectorFromString(@"handleHomeButtonSinglePressUp");
		if (uiControllerClass && [uiControllerClass respondsToSelector:sharedSel]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
			id controller = [uiControllerClass performSelector:sharedSel];
			if (controller && [controller respondsToSelector:handleSel]) {
				[controller performSelector:handleSel];
			}
#pragma clang diagnostic pop
		}
	});
}

%group RBAppHooks
%hook UIWindow

- (void)makeKeyAndVisible {
	%orig;
	[[RBGestureManager sharedManager] attachToWindowIfNeeded:self];
}

- (void)setRootViewController:(UIViewController *)rootViewController {
	%orig;
	if (!self.hidden) {
		[[RBGestureManager sharedManager] attachToWindowIfNeeded:self];
	}
}

- (void)setHidden:(BOOL)hidden {
	%orig;
	if (!hidden) {
		[[RBGestureManager sharedManager] attachToWindowIfNeeded:self];
	}
}

%end
%end

%ctor {
	NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
	if (bundleID.length == 0) {
		return;
	}

	NSString *execPath = [[NSBundle mainBundle] executablePath] ?: @"";
	if ([execPath containsString:@".appex/"]) {
		return;
	}

	CFNotificationCenterRef center = CFNotificationCenterGetDarwinNotifyCenter();
	if ([bundleID isEqualToString:@"com.apple.springboard"]) {
		CFNotificationCenterAddObserver(center, NULL, RBGoHomeCallback, (__bridge CFStringRef)kRBNotifyGoHome, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
		return;
	}

	if ([bundleID isEqualToString:@"com.apple.Spotlight"] ||
		[bundleID isEqualToString:@"com.apple.PosterBoard"] ||
		[bundleID isEqualToString:@"com.apple.InputUI"]) {
		return;
	}

	CFNotificationCenterAddObserver(center, NULL, RBPrefsChanged, (__bridge CFStringRef)kRBNotifyPrefsChanged, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
	CFNotificationCenterAddObserver(center, NULL, RBPreviewZones, (__bridge CFStringRef)kRBNotifyPreviewZones, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
	%init(RBAppHooks);
}
