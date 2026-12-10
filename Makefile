TARGET := iphone:clang:latest:14.0
ARCHS := arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = WCLiquidGlass

WCLiquidGlass_FILES = Tweak.m
WCLiquidGlass_CFLAGS = -fobjc-arc -O2
WCLiquidGlass_FRAMEWORKS = Foundation
# 禁用自动链接 CydiaSubstrate，确保在全能签等非越狱自签环境中零依赖加载
WCLiquidGlass_LIBRARIES =
WCLiquidGlass_LDFLAGS = -Wl,-dead_strip

include $(THEOS_MAKE_PATH)/tweak.mk
