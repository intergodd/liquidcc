THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64
TARGET = iphone:clang:latest:18.0
include $(THEOS)/makefiles/common.mk
APPLICATION_NAME = LiquidCCDemo
LiquidCCDemo_FILES = Demo/main.m Engine/GlassView.m Engine/GlassRenderer.m Engine/TextureManager.m
LiquidCCDemo_FRAMEWORKS = UIKit QuartzCore Metal MetalKit
LiquidCCDemo_CFLAGS = -fobjc-arc -Wall -Wextra
LiquidCCDemo_RESOURCE_DIRS = Demo/Resources Engine/Resources
include $(THEOS_MAKE_PATH)/application.mk
