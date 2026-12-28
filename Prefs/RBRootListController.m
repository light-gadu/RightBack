#import "RBRootListController.h"
#import "RBConfig.h"

@implementation RBRootListController

- (NSArray *)specifiers {
	if (!_specifiers) {
		_specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
	}
	return _specifiers;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"RightBack";
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
	[super setPreferenceValue:value specifier:specifier];
	[RBConfig postNotification:kRBNotifyPrefsChanged];
}

- (void)previewZones:(PSSpecifier *)specifier {
	[RBConfig postNotification:kRBNotifyPrefsChanged];
	[RBConfig postNotification:kRBNotifyPreviewZones];
}

- (void)resetZones:(PSSpecifier *)specifier {
	[RBConfig setFloat:0.0 forKey:kRBKeyRightMinY];
	[RBConfig setFloat:100.0 forKey:kRBKeyRightMaxY];
	[RBConfig setFloat:0.0 forKey:kRBKeyLeftMinY];
	[RBConfig setFloat:100.0 forKey:kRBKeyLeftMaxY];
	[self reloadSpecifiers];
	[RBConfig postNotification:kRBNotifyPreviewZones];
}

@end
