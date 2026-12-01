// The remembered Battle.net sign-in, as the launcher decides it: off unless the player chose it and
// the experimental login is on, a session counted only when one was established while it was on,
// forgotten with the setting, and opened only after the device owner said yes. The WebKit store
// itself is the browser's; what is checked here is every decision that guards it.
//
// A test host has no one to answer Touch ID, Face ID or a passcode, so the owner check is given its
// answer through the class's seam, and the defaults it writes are this process's own domain.
#import <Foundation/Foundation.h>
#import "../launcher/WoW/BattleNetRememberedSignIn.h"

static int failures;

static void check(BOOL condition, NSString *what) {
    if (condition) { printf("ok   %s\n", what.UTF8String); return; }
    failures++;
    printf("FAIL %s\n", what.UTF8String);
}

// The owner check answers on the main queue, so the loop has to run for it to arrive.
static int unlock(void) {
    __block int answer = -1;
    [TKBattleNetRememberedSignIn unlockWithReason:@"test" completion:^(BOOL unlocked) {
        check(NSThread.isMainThread, @"the owner check answers on the main queue");
        answer = unlocked ? 1 : 0;
    }];
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5];
    while (answer < 0 && deadline.timeIntervalSinceNow > 0)
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    return answer;
}

int main(void) {
    @autoreleasepool {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        for (NSString *key in @[@"WoWBrowserLogin", @"WoWBrowserLoginRemember", @"WoWBrowserLoginRemembered"])
            [defaults removeObjectForKey:key];

        // Nothing chosen: nothing is remembered, and a completed sign-in does not change that.
        check(![TKBattleNetRememberedSignIn enabled], @"off by default");
        [TKBattleNetRememberedSignIn sessionEstablished];
        check(![TKBattleNetRememberedSignIn hasSession], @"a sign-in while it is off keeps nothing");

        // Chosen, but the experimental login is off: still off. It is part of that feature.
        [TKBattleNetRememberedSignIn setEnabled:YES];
        check(![TKBattleNetRememberedSignIn enabled], @"off while the experimental login is off");
        [defaults setBool:YES forKey:@"WoWBrowserLogin"];
        check([TKBattleNetRememberedSignIn enabled], @"on once both are on");
        check(![TKBattleNetRememberedSignIn hasSession], @"turning it on remembers nothing by itself");

        // A sign-in completed while it is on is what the next one may reuse.
        [TKBattleNetRememberedSignIn sessionEstablished];
        check([TKBattleNetRememberedSignIn hasSession], @"a completed sign-in is remembered");

        // The experimental login going off hides the session at once, before anything is cleared.
        [defaults setBool:NO forKey:@"WoWBrowserLogin"];
        check(![TKBattleNetRememberedSignIn hasSession], @"no remembered session while the login is off");
        [defaults setBool:YES forKey:@"WoWBrowserLogin"];

        // Forget clears the session, not the choice; turning it off clears both.
        [TKBattleNetRememberedSignIn forget];
        check(![TKBattleNetRememberedSignIn hasSession], @"forget drops the session");
        check([TKBattleNetRememberedSignIn enabled], @"forget keeps the choice");
        [TKBattleNetRememberedSignIn sessionEstablished];
        [TKBattleNetRememberedSignIn setEnabled:NO];
        check(![TKBattleNetRememberedSignIn enabled], @"turned off");
        [TKBattleNetRememberedSignIn setEnabled:YES];
        check(![TKBattleNetRememberedSignIn hasSession], @"turning it off forgot the session too");

        // The store is found again after a relaunch: one fixed identity.
        NSUUID *store = [TKBattleNetRememberedSignIn storeIdentifier];
        check(store != nil && [store isEqual:[TKBattleNetRememberedSignIn storeIdentifier]],
              @"the remembered store has one fixed identity");

        // The owner check: its answer is the answer, and the device's own biometry is named.
        [TKBattleNetRememberedSignIn useBiometryName:@"Touch ID" unlockAnswer:@YES];
        check([[TKBattleNetRememberedSignIn biometryName] isEqual:@"Touch ID"], @"the biometry is named");
        check(unlock() == 1, @"an owner who passes opens the remembered session");
        [TKBattleNetRememberedSignIn useBiometryName:nil unlockAnswer:@NO];
        check([TKBattleNetRememberedSignIn biometryName] == nil, @"no biometry: the passcode is asked");
        check(unlock() == 0, @"a refused owner check keeps it closed");
        [TKBattleNetRememberedSignIn useBiometryName:nil unlockAnswer:nil];

        for (NSString *key in @[@"WoWBrowserLogin", @"WoWBrowserLoginRemember", @"WoWBrowserLoginRemembered"])
            [defaults removeObjectForKey:key];
    }
    if (failures) {
        printf("test_battlenet_remembered_signin: %d failure(s)\n", failures);
        return 1;
    }
    printf("test_battlenet_remembered_signin: PASS\n");
    return 0;
}
