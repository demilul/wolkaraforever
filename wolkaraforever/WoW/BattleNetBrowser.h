#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
@interface TKBattleNetBrowser : UIViewController
// Removes everything this feature keeps: the in-memory session, the remembered one, its flag
// and any pending launch ticket.
+ (void)clearSavedSignInWithCompletion:(void (^)(void))completion;
// Removes only the remembered session and its flag, for turning "Remember sign-in" off.
+ (void)forgetRememberedSignInWithCompletion:(void (^)(void))completion;
// `remembered` opens the persistent store of TKBattleNetRememberedSignIn; otherwise the session
// lives in memory and ends with the process.
- (instancetype)initWithRegion:(NSString *)region locale:(NSString *)locale remembered:(BOOL)remembered;
@property(nonatomic, copy, nullable) void (^completion)(BOOL received);
@end
NS_ASSUME_NONNULL_END
