
ARCHS = arm64
TARGET = iphone:clang:latest:15.0

THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = AZRAControlCenter

AZRAControlCenter_FILES = \
    AZRAControlCenterModule.m \
    AZRAControlCenterViewController.m

AZRAControlCenter_CFLAGS = -fobjc-arc

AZRAControlCenter_FRAMEWORKS = \
    UIKit \
    Foundation

AZRAControlCenter_PRIVATE_FRAMEWORKS = \
    ControlCenterUIKit

AZRAControlCenter_INSTALL_PATH = \
    /Library/ControlCenter/Bundles

AZRAControlCenter_BUNDLE_EXTENSION = bundle

include $(THEOS_MAKE_PATH)/bundle.mk
