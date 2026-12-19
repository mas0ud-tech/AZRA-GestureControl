
ARCHS = arm64
TARGET = iphone:clang:latest:15.0

INSTALL_TARGET_PROCESSES = SpringBoard

THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

SUBPROJECTS += ControlCenter

TWEAK_NAME = AZRAGestureControl

AZRAGestureControl_FILES = \
    Tweak.xm \
    Core/AZCameraManager.m \
    Core/AZGestureEngine.m \
    Core/AZMediaMonitor.m \
    Core/AZMediaController.m \
    Core/AZGestureCoordinator.m \
    Core/AZControlCenterModule.m

AZRAGestureControl_CFLAGS = -fobjc-arc

AZRAGestureControl_FRAMEWORKS = \
    UIKit \
    AVFoundation \
    Vision \
    CoreMedia \
    CoreVideo \
    MediaPlayer

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
