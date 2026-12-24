// What Swift sees of the sound: the core, and the way out of the Mac.
#pragma once
#include "core.h"
#import <AVFoundation/AVFoundation.h>

/// Opens the Mac's output and lets a core play there. Nothing of the sound itself is in here. All of it is for the main thread, but `render` and `thread`
@interface Output : NSObject
@property (nonatomic, readonly, nonnull) Core *core;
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
