include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = RightBackPrefs

RightBackPrefs_FILES = RBRootListController.m RBExcludedAppsController.m ../Shared/RBConfig.m
RightBackPrefs_FRAMEWORKS = UIKit Foundation CoreGraphics
# Preferences framework ships inside the iOS shared cache without a stub.
RightBackPrefs_LDFLAGS = -undefined dynamic_lookup
RightBackPrefs_CFLAGS = -fobjc-arc -I$(THEOS_PROJECT_DIR)/Prefs -I$(THEOS_PROJECT_DIR)/Shared
RightBackPrefs_INSTALL_PATH = /Library/PreferenceBundles
RightBackPrefs_RESOURCE_DIRS = Resources

include $(THEOS_MAKE_PATH)/bundle.mk
