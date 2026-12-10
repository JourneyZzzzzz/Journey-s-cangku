//
//  Tweak.m
//  WCLiquidGlass
//
//  在非 iPhone Duo 的直板机上，为微信 8.0.81+ 开启液态玻璃（Liquid Glass）界面。
//  纯 Objective-C Runtime 实现，零第三方依赖（不依赖 CydiaSubstrate / ElleKit），
//  可直接通过全能签 / 轻松签 / Sideloadly 注入自签微信，亦兼容越狱环境。
//
//  原理（参考 PIE-xu/WCDuoGlass 逆向结论）：
//    +[WCUIConfig isLiquidGlassRedesignEnabled]
//      = [DeviceInfo isiPhoneDuo] || [[WCLiquidGlassRedesignState sharedState] enabled]
//
//  不 Hook [DeviceInfo isiPhoneDuo]，以保证直板机上 supportVerticalBar == NO，
//  避免触发 iPhone Duo 的右侧竖排 TabBar 导致布局错位。
//

#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <os/log.h>

static os_log_t wc_glass_log(void) {
    static os_log_t log = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        log = os_log_create("com.wcduoglass.tweak", "LiquidGlass");
    });
    return log;
}

static BOOL wc_hooked_returnYES(id self, SEL _cmd) {
    return YES;
}

static BOOL wc_replaceClassMethodReturnYES(const char *className, const char *selName) {
    Class cls = objc_getClass(className);
    if (!cls) {
        os_log_info(wc_glass_log(), "[WCLiquidGlass] Class not found: %{public}s", className);
        return NO;
    }

    SEL sel = sel_registerName(selName);
    Method method = class_getClassMethod(cls, sel);
    if (!method) {
        os_log_info(wc_glass_log(), "[WCLiquidGlass] Class method not found: +[%{public}s %{public}s]", className, selName);
        return NO;
    }

    method_setImplementation(method, (IMP)wc_hooked_returnYES);
    os_log_info(wc_glass_log(), "[WCLiquidGlass] Hooked +[%{public}s %{public}s] -> YES", className, selName);
    return YES;
}

static BOOL wc_replaceInstanceMethodReturnYES(const char *className, const char *selName) {
    Class cls = objc_getClass(className);
    if (!cls) {
        os_log_info(wc_glass_log(), "[WCLiquidGlass] Class not found: %{public}s", className);
        return NO;
    }

    SEL sel = sel_registerName(selName);
    Method method = class_getInstanceMethod(cls, sel);
    if (!method) {
        os_log_info(wc_glass_log(), "[WCLiquidGlass] Instance method not found: -[%{public}s %{public}s]", className, selName);
        return NO;
    }

    method_setImplementation(method, (IMP)wc_hooked_returnYES);
    os_log_info(wc_glass_log(), "[WCLiquidGlass] Hooked -[%{public}s %{public}s] -> YES", className, selName);
    return YES;
}

static void wc_applyHooks(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // 跳过 App Extension（如通知服务、分享扩展等），避免不必要的影响
        NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
        if ([bundlePath hasSuffix:@".appex"]) {
            os_log_info(wc_glass_log(), "[WCLiquidGlass] Skip app extension: %{public}@", bundlePath);
            return;
        }

        // 不写死 com.tencent.xin，兼容全能签多开修改 Bundle ID 的场景
        // 直接检测微信核心类是否存在
        if (!objc_getClass("WCUIConfig")) {
            os_log_info(wc_glass_log(), "[WCLiquidGlass] WCUIConfig not present in this process, skipping.");
            return;
        }

        // 1. 核心总开关：+[WCUIConfig isLiquidGlassRedesignEnabled]
        wc_replaceClassMethodReturnYES("WCUIConfig", "isLiquidGlassRedesignEnabled");

        // 2. 状态单例兜底：-[WCLiquidGlassRedesignState enabled]
        wc_replaceInstanceMethodReturnYES("WCLiquidGlassRedesignState", "enabled");
    });
}

__attribute__((constructor))
static void wc_liquid_glass_init(void) {
    @autoreleasepool {
        wc_applyHooks();
    }
}
