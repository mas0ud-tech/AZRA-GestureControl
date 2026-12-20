
TARGET := iphone:clang:latest:15.0

THEOS_PACKAGE_SCHEME = rootless

INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = AZRAControlCenter

AZRAControlCenter_BUNDLE_EXTENSION = bundle

AZRAControlCenter_FILES = \
    AZRAControlCenterModule.m

AZRAControlCenter_CFLAGS = -fobjc-arc

AZRAControlCenter_FRAMEWORKS = \
    UIKit

AZRAControlCenter_PRIVATE_FRAMEWORKS = \
    ControlCenterUIKit

AZRAControlCenter_INSTALL_PATH = \
    /Library/ControlCenter/Bundles/

include $(THEOS_MAKE_PATH)/bundle.mk
