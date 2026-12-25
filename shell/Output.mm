#import "Output.h"
#include <atomic>
#include <memory>
#include <pthread.h>

// What an example brings: its mac/core.h has these. One thread asks for things (the main one here), and only core_fill is for the one that renders
#define ON_AUDIO noexcept [[clang::nonblocking]]                    // the compiler refuses what could wait in there: locks, malloc, free
extern "C" {
Core *core_make(double rate);                                       // rate: samples a second. It begins without a sound
void core_free(Core *core);                                         // when nobody renders any more
void core_fill(Core *core, float *left, float *right, int frames) ON_AUDIO;
void core_play(Core *core, bool on);                                // with a fade
bool core_rests(const Core *core);                                  // off, and the fade is over
void core_halt(Core *core);                                         // nobody renders any more, so it rests at once
void core_tidy(Core *core);                                         // some 30 times a second: frees what nobody hears any more
}

namespace {
constexpr double USUAL = 48000;                                     // samples a second, until the output says its own: that of the Mac's own speakers
constexpr NSTimeInterval MOST = 0.3;                                // seconds that `end` waits: many times the fade of 20 ms, if an output hangs
using Thread = std::atomic<uint64_t>;
uint64_t this_thread() ON_AUDIO {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wfunction-effects"               // it only reads a register, but its header doesn't say so
    return uint64_t(pthread_self());
#pragma clang diagnostic pop
}

// The audio thread is only ever in here
OSStatus render(Core *core, Thread *thread, AVAudioFrameCount frames, AudioBufferList *to) ON_AUDIO {
    thread->store(this_thread(), std::memory_order_relaxed);
    core_fill(core, static_cast<float *>(to->mBuffers[0].mData), static_cast<float *>(to->mBuffers[1].mData), int(frames));      // two sides: `format` below
    return noErr;
}
}

@implementation Output {
    AVAudioEngine *engine;
    AVAudioSourceNode *node;
    std::unique_ptr<Thread> thread;
    BOOL wanted, here;                                              // wanted: somebody pressed play. here: for checks, see renderHereAtRate
    NSDate *rested;                                                 // since when the core rests, while the engine still runs
}
@synthesize rate;
- (instancetype)init {
    if ((self = [super init])) { thread = std::make_unique<Thread>(0); rate = USUAL; _core = core_make(rate); }
    return self;
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; [engine stop]; core_free(_core); }
+ (uint64_t)thread { return this_thread(); }
- (uint64_t)renderThread { return thread->load(); }

- (NSString *)why:(NSError *)error { return error.localizedDescription ?: @"it doesn't say why."; }
/// a new engine with one node, and a core of its rate
- (NSString *)open {
    if (!engine) {
        engine = [AVAudioEngine new];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(changed:) name:AVAudioEngineConfigurationChangeNotification object:engine];
    }
    const double now = here ? rate : [engine.outputNode outputFormatForBus:0].sampleRate;
    if (now <= 0) return @"this Mac has no sound output right now.";
    if (node && now == rate) return nil;
    if (node) { [engine stop]; [engine detachNode:node]; node = nil; }
    if (now != rate) {
        rate = now;
        core_free(_core); _core = core_make(rate);                  // nobody renders: the engine stands still
        if (self.renewed) self.renewed();
    }
    AVAudioFormat *format = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:rate channels:2];
    Core *core = _core; Thread *seen = thread.get();
    NSError *error;
    if (@available(macOS 27.0, *)) {
        node = [[AVAudioSourceNode alloc] initWithFormat:format realtimeSafeRenderBlock:^OSStatus(BOOL *, const AudioTimeStamp *, AVAudioFrameCount frames, AudioBufferList *to) noexcept CA_REALTIME_API {
            return render(core, seen, frames, to); }];
        [engine attachNode:node];
        if (![engine connect:node to:engine.mainMixerNode format:format error:&error]) {
            [engine detachNode:node]; node = nil;                   // so the next `play` tries again
            return [self why:error];
        }
    } else {
        node = [[AVAudioSourceNode alloc] initWithFormat:format renderBlock:^OSStatus(BOOL *, const AudioTimeStamp *, AVAudioFrameCount frames, AudioBufferList *to) {
            return render(core, seen, frames, to); }];
        [engine attachNode:node];
        [engine connect:node to:engine.mainMixerNode format:format];
    }
    return nil;
}
- (NSString *)play {
    wanted = YES; rested = nil;
    NSString *wrong = [self open];
    NSError *error;
    if (!wrong && !engine.running && ![engine startAndReturnError:&error]) wrong = [self why:error];
    if (wrong) { [self letGo]; return wrong; }
    core_play(_core, true);
    return nil;
}
- (void)stop { wanted = NO; core_play(_core, false); }
- (void)letGo { wanted = NO; [engine stop]; core_play(_core, false); core_halt(_core); rested = nil; }
/// what the core has rendered still has to come out of the speakers: the last piece, and what the output itself takes
- (BOOL)out {
    if (!core_rests(_core)) { rested = nil; return NO; }
    rested = rested ?: [NSDate date];
    return -rested.timeIntervalSinceNow >= engine.outputNode.presentationLatency + engine.outputNode.AUAudioUnit.maximumFramesToRender / rate;
}
- (void)end {
    if (!engine) return;
    [self stop];
    NSDate *most = [NSDate dateWithTimeIntervalSinceNow:MOST];
    while (!here && engine.running && ![self out] && most.timeIntervalSinceNow > 0) [NSThread sleepForTimeInterval:0.002];
    [self letGo];
}
- (void)tidy {
    core_tidy(_core);
    if (!wanted && !here && engine.running && [self out]) [self letGo];
}
// The output is another one, and the engine has stopped. This comes on a thread of the engine's
- (void)changed:(NSNotification *)n {
    dispatch_async(dispatch_get_main_queue(), ^{
        const BOOL goes_on = self->wanted;
        [self letGo];
        NSString *wrong = goes_on ? [self play] : nil;
        if (wrong && self.failed) self.failed(wrong);
    });
}

- (NSString *)renderHereAtRate:(double)r {
    [self letGo];
    engine = nil; node = nil; here = YES;
    engine = [AVAudioEngine new];
    AVAudioFormat *format = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:r channels:2];
    NSError *error;
    if (![engine enableManualRenderingMode:AVAudioEngineManualRenderingModeOffline format:format maximumFrameCount:4096 error:&error]) return [self why:error];
    if (r != rate) { rate = r; core_free(_core); _core = core_make(r); if (self.renewed) self.renewed(); }
    return nil;
}
- (AVAudioPCMBuffer *)render:(AVAudioFrameCount)frames {
    AVAudioPCMBuffer *to = [[AVAudioPCMBuffer alloc] initWithPCMFormat:engine.manualRenderingFormat frameCapacity:frames];
    return [engine renderOffline:frames toBuffer:to error:nil] == AVAudioEngineManualRenderingStatusSuccess ? to : nil;
}
@end
