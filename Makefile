
ARCHS = arm64
TARGET = iphone:clang:latest:15.0

THEOS_PACKAGE_SCHEME = rootless

INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

SUBPROJECTS += ControlCenter

TWEAK_NAME = AZRAGestureControl

AZRAGestureControl_FILES = \
    Tweak.xm \
    Core/AZCameraManager.m \
    Core/AZGestureEngine.m \
    Core/AZMediaMonitor.m \
    Core/AZMediaController.m \
    Core/AZGestureCoordinator.m

AZRAGestureControl_CFLAGS = -fobjc-arc

AZRAGestureControl_FRAMEWORKS = \
    UIKit \
    Foundation \
    AVFoundation \
    Vision \
    CoreMedia \
    CoreVideo \
    QuartzCore \
    MediaPlayer

AZRAGestureControl_PRIVATE_FRAMEWORKS = \
    MediaRemote

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
