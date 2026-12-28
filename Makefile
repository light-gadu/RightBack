export THEOS_PACKAGE_SCHEME = rootless
export ARCHS = arm64 arm64e
export TARGET = iphone:clang:latest:15.0
export DEBUG = 0
export FINAL_PACKAGE = 1

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = RightBack

RightBack_FILES = \
	Tweak/Tweak.xm \
	Tweak/RBGestureManager.m \
	Tweak/RBIndicatorView.m \
	Shared/RBConfig.m
RightBack_CFLAGS = -fobjc-arc -I$(THEOS_PROJECT_DIR)/Tweak -I$(THEOS_PROJECT_DIR)/Shared
RightBack_FRAMEWORKS = Foundation UIKit WebKit QuartzCore CoreGraphics

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk

INSTALL_TARGET_PROCESSES = SpringBoard
