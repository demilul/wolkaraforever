#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN
// The Battle.net web session, kept on this device - only when the player turned it on.
//
// By default the experimental login's browser session lives in memory and ends with the process,
// so every Play signs in again, password and authenticator included. A player who chooses
// "Remember sign-in" keeps the session in a persistent WebKit store of its own (never the add-on
// browser's), so Battle.net can answer the next sign-in without asking again. That session can
// mint launch tickets, so it is never used without the device owner: before the remembered
// session is opened, Touch ID, Face ID or the device passcode is asked, and when that is refused
// the sign-in runs in the in-memory store as if nothing were remembered.
//
// This class holds the decisions and the flags - whether remembering is on, whether a session was
// established, the store's identity and the owner check. The WebKit store itself is the browser's
// (BattleNetBrowser.m), which also removes its data whenever this class forgets it. No cookie,
// ticket or credential passes through here; the flags say only that something exists.
@interface TKBattleNetRememberedSignIn : NSObject
// On only while the experimental login (`WoWBrowserLogin`) is on and the player chose it.
+ (BOOL)enabled;
// Turning it off forgets the established-session flag; the caller removes the web data.
+ (void)setEnabled:(BOOL)enabled;
// Whether a sign-in completed while remembering was on, so the next one may skip the password.
+ (BOOL)hasSession;
// A sign-in completed in the remembered store. Ignored while remembering is off.
+ (void)sessionEstablished;
// Forgets the established-session flag. The setting itself is left as it is.
+ (void)forget;
// The persistent WebKit store's identity: fixed, so the same store is found after a relaunch.
+ (NSUUID *)storeIdentifier;
// "Touch ID", "Face ID" or "Optic ID" when the device has one enrolled, otherwise nil (the
// passcode is what will be asked; the caller words that in the app's language).
+ (nullable NSString *)biometryName;
// Asks the device owner (biometry, falling back to the passcode). The completion runs on the main
// queue, once, with whether the owner confirmed.
+ (void)unlockWithReason:(NSString *)reason completion:(void (^)(BOOL unlocked))completion;
// Test seam: a fixed biometry name and unlock answer, because a test host has no one to ask.
// Never called by the app.
+ (void)useBiometryName:(nullable NSString *)name unlockAnswer:(nullable NSNumber *)answer;
@end
NS_ASSUME_NONNULL_END
