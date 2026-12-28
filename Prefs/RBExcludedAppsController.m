#import "RBExcludedAppsController.h"
#import "RBConfig.h"
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>

static NSString *const kRBBundleKey = @"rbBundleID";

@protocol RBLSAppProxy <NSObject>
- (NSString *)bundleIdentifier;
- (NSString *)localizedName;
- (NSString *)displayName;
@end

@protocol RBLSWorkspace <NSObject>
+ (id)defaultWorkspace;
- (NSArray *)allInstalledApplications;
@end

@implementation RBExcludedAppsController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"Excluded Apps";
}

- (NSArray *)specifiers {
	if (!_specifiers) {
		NSMutableArray *specs = [NSMutableArray array];
		PSSpecifier *group = [PSSpecifier groupSpecifierWithName:@""];
		[group setProperty:@"Disable RightBack inside specific apps (such as games or drawing apps)." forKey:@"footerText"];
		[specs addObject:group];

		for (NSDictionary *app in [self installedApps]) {
			PSSpecifier *spec = [PSSpecifier preferenceSpecifierNamed:app[@"name"]
															   target:self
																  set:@selector(setAppExcluded:specifier:)
																  get:@selector(readAppExcluded:)
															   detail:nil
																 cell:PSSwitchCell
																 edit:nil];
			[spec setProperty:app[@"bundleID"] forKey:kRBBundleKey];
			[spec setProperty:app[@"bundleID"] forKey:@"id"];
			[specs addObject:spec];
		}
		_specifiers = specs;
	}
	return _specifiers;
}

- (id)readAppExcluded:(PSSpecifier *)specifier {
	NSString *bid = [specifier propertyForKey:kRBBundleKey];
	return @([[RBConfig excludedAppsSet] containsObject:bid]);
}

- (void)setAppExcluded:(id)value specifier:(PSSpecifier *)specifier {
	NSString *bid = [specifier propertyForKey:kRBBundleKey];
	if (bid.length == 0) {
		return;
	}
	NSMutableArray *list = [[RBConfig excludedApps] mutableCopy];
	if ([value boolValue]) {
		if (![list containsObject:bid]) {
			[list addObject:bid];
		}
	} else {
		[list removeObject:bid];
	}
	[RBConfig setExcludedApps:list];
}

- (NSArray<NSDictionary *> *)installedApps {
	NSMutableDictionary<NSString *, NSString *> *map = [NSMutableDictionary dictionary];
	Class workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
	if (!workspaceClass) {
		dlopen("/System/Library/PrivateFrameworks/MobileCoreServices.framework/MobileCoreServices", RTLD_LAZY);
		workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
	}
	if (workspaceClass) {
		id<RBLSWorkspace> ws = [(id<RBLSWorkspace>)workspaceClass defaultWorkspace];
		if ([ws respondsToSelector:@selector(allInstalledApplications)]) {
			for (id obj in [ws allInstalledApplications]) {
				id<RBLSAppProxy> proxy = (id<RBLSAppProxy>)obj;
				NSString *bid = [proxy respondsToSelector:@selector(bundleIdentifier)] ? [proxy bundleIdentifier] : nil;
				if (![bid isKindOfClass:[NSString class]] || bid.length == 0) {
					continue;
				}
				if ([bid hasPrefix:@"com.apple.springboard"] || [bid isEqualToString:@"com.apple.Preferences"]) {
					continue;
				}
				NSString *name = [proxy respondsToSelector:@selector(localizedName)] ? [proxy localizedName] : nil;
				if ((![name isKindOfClass:[NSString class]] || name.length == 0) &&
					[proxy respondsToSelector:@selector(displayName)]) {
					name = [proxy displayName];
				}
				map[bid] = name.length > 0 ? name : bid;
			}
		}
	}

	NSMutableArray<NSDictionary *> *apps = [NSMutableArray arrayWithCapacity:map.count];
	for (NSString *bid in map) {
		[apps addObject:@{ @"bundleID": bid, @"name": map[bid] }];
	}
	[apps sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
		return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
	}];
	return apps;
}

@end
