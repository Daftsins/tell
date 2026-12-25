// The way out of the Mac, for an example that makes sound. shell/build.sh takes it in if the example's bridge.h has it. What plays there is the
// example's own Core: on top of Output.mm stands what that has to have.
#pragma once
#import <AVFoundation/AVFoundation.h>
typedef struct Core Core;

/// Opens the Mac's output and lets a core play there. Nothing of the sound itself is in here. All of it is for the main thread, but `render` and `thread`
@interface Output : NSObject
@property (nonatomic, readonly, nonnull) Core *core;
@property (nonatomic, readonly) double rate;                         // samples a second, of that core
/// `core` is another one now, without a sound yet: the output has another rate
@property (nonatomic, copy, nullable) void (^renewed)(void);
/// it played, the output became another one, and that one can't be opened. Gets why
@property (nonatomic, copy, nullable) void (^failed)(NSString * _Nonnull);
/// which thread rendered last. 0: none yet
@property (nonatomic, readonly) uint64_t renderThread;
+ (uint64_t)thread;                                                 // the one that asks, in the same numbers
- (nullable NSString *)play;                                        // begins with a fade. Gives what went wrong, or nil
- (void)stop;                                                       // a fade. When it is over, `tidy` lets the output go
- (void)end;                                                        // the same, and it only comes back when that is done
- (void)tidy;                                                       // some 30 times a second, see core_tidy
/// For checks: from now on nothing goes to the speakers, only to whom asks for it with `render`, through all that is between the core and them
- (nullable NSString *)renderHereAtRate:(double)rate;
- (nullable AVAudioPCMBuffer *)render:(AVAudioFrameCount)frames;    // no more than 4096
@end
