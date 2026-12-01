#import "BattleNetRememberedSignIn.h"
#import "../App/WolkaraForeverLog.h"
#import <LocalAuthentication/LocalAuthentication.h>

// The experimental login's own switch, which this feature is part of.
static NSString *const LoginDefaultsKey = @"WoWBrowserLogin";
// The player's choice, and whether a session was established under it. Flags only.
static NSString *const RememberDefaultsKey = @"WoWBrowserLoginRemember";
static NSString *const SessionDefaultsKey = @"WoWBrowserLoginRemembered";
// The persistent store's identity. Fixed on purpose: a new one per launch would be a new,
// empty store every time, which is the in-memory behaviour with files left behind.
static NSString *const StoreIdentifier = @"8D4C1E2A-5B7F-4A39-9C61-3E0F7B2D9A14";

// Test seam only.
static NSString *BiometryOverride;
static NSNumber *UnlockOverride;
static BOOL SeamInstalled;

@implementation TKBattleNetRememberedSignIn

+ (BOOL)enabled {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    return [defaults boolForKey:LoginDefaultsKey] && [defaults boolForKey:RememberDefaultsKey];
}

+ (void)setEnabled:(BOOL)enabled {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:enabled forKey:RememberDefaultsKey];
    if (!enabled) [defaults setBool:NO forKey:SessionDefaultsKey];
    WKLog("battle-login", @"remembered sign-in %@", enabled ? @"turned on" : @"turned off");
}

+ (BOOL)hasSession {
    return [self enabled] && [NSUserDefaults.standardUserDefaults boolForKey:SessionDefaultsKey];
}

+ (void)sessionEstablished {
    if (![self enabled]) return;
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:SessionDefaultsKey];
    WKLog("battle-login", @"remembered sign-in: session kept on this device");
}

+ (void)forget {
    [NSUserDefaults.standardUserDefaults setBool:NO forKey:SessionDefaultsKey];
}

+ (NSUUID *)storeIdentifier {
    return [[NSUUID alloc] initWithUUIDString:StoreIdentifier];
}

+ (nullable NSString *)biometryName {
    if (SeamInstalled) return BiometryOverride;
    LAContext *context = [LAContext new];
    if (![context canEvaluatePolicy:LAPolicyDeviceOwnerAuthenticationWithBiometrics error:NULL]) return nil;
    switch (context.biometryType) {
        case LABiometryTypeTouchID: return @"Touch ID";
        case LABiometryTypeFaceID: return @"Face ID";
        default: break;
    }
    if (@available(iOS 17.0, macOS 14.0, *)) {
        if (context.biometryType == LABiometryTypeOpticID) return @"Optic ID";
    }
    return nil;
}

+ (void)unlockWithReason:(NSString *)reason completion:(void (^)(BOOL unlocked))completion {
    void (^finish)(BOOL) = ^(BOOL unlocked) {
        WKLog("battle-login", @"remembered sign-in: owner check %@", unlocked ? @"passed" : @"refused");
        dispatch_async(dispatch_get_main_queue(), ^{ completion(unlocked); });
    };
    if (SeamInstalled) {
        finish(UnlockOverride.boolValue);
        return;
    }
    // Biometry with the passcode as its fallback: a remembered session is never opened for
    // someone who could not unlock the device.
    LAContext *context = [LAContext new];
    NSError *error = nil;
    if (![context canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&error]) {
        // No passcode set: there is nothing to check the owner against, so the remembered
        // session is not used.
        finish(NO);
        return;
    }
    [context evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:reason
                      reply:^(BOOL success, __unused NSError *evaluationError) {
        finish(success);
    }];
}

+ (void)useBiometryName:(nullable NSString *)name unlockAnswer:(nullable NSNumber *)answer {
    SeamInstalled = name != nil || answer != nil;
    BiometryOverride = [name copy];
    UnlockOverride = answer;
}

@end
