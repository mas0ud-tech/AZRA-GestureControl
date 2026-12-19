
ARCHS = arm64
TARGET = iphone:clang:latest:15.0

INSTALL_TARGET_PROCESSES = SpringBoard

THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = AZRAGestureControl

AZRAGestureControl_FILES = Tweak.xm

AZRAGestureControl_CFLAGS = -fobjc-arc
AZRAGestureControl_FRAMEWORKS = UIKit AVFoundation Vision CoreMedia CoreVideo

include $(THEOS_MAKE_PATH)/tweak.mk
