#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// The stages of the chain, in execution order. The chain runs ENV -> KRW
/// INIT -> KERNEL READ -> KERNEL WRITE -> SPTM -> CLEANUP. The first failing
/// stage halts the chain; CLEANUP still runs whenever a kernel session was
/// started, because the Terminus socket carrier must be restored before the
/// process exits.
typedef NS_ENUM(NSInteger, ChainStage) {
    ChainStageEnv = 0,
    ChainStageKrwInit,
    ChainStageKernelRead,
    ChainStageKernelWrite,
    ChainStageSptm,
    ChainStageCleanup,
    ChainStageCount
};

typedef NS_ENUM(NSInteger, ChainEventKind) {
    ChainEventStageStarted = 0,
    ChainEventStagePassed,
    ChainEventStageFailed,
    ChainEventStageSkipped,
    ChainEventLog
};

/// Human-readable name for a stage, e.g. "1. ENV / offsets lookup".
FOUNDATION_EXPORT NSString* ChainStageName(ChainStage stage);

/// Runs the whole chain on a background queue. `onEvent` reports every stage
/// transition and every log line emitted by the kernel primitive (it can be
/// chatty during krw_init). `completion` reports whether the chain reached
/// the SPTM halt with a clean kernel teardown; it is always called exactly
/// once, on a background queue.
FOUNDATION_EXPORT void ChainRun(void (^onEvent)(ChainEventKind kind, ChainStage stage, NSString* detail),
                                void (^completion)(BOOL haltedAtSptmCleanly));

NS_ASSUME_NONNULL_END