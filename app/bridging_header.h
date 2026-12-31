#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Human-readable name for chain stage `stage` (values from chain_run.h).
FOUNDATION_EXPORT NSString* ChainStageName(NSInteger stage);

/// Runs the full chain on a background queue:
///   1 ENV/offsets lookup -> 2 KRW init -> 3 kernel read proof ->
///   4 kernel write proof -> 5 RemoteCall overlay proof into SpringBoard ->
///   6 SPTM (fails: no primitive bound in this build)
///   -> 7 cleanup (krw_deinit always runs once init was attempted).
///
/// `onEvent` reports (kind, stage, detail) with kind:
///   0 stage started, 1 stage passed, 2 stage failed, 3 stage skipped,
///   4 log line (free-form text from the primitive).
///
/// `completion` is called exactly once with YES when every stage passed —
/// including the overlay proof — and the chain reached the SPTM halt with a
/// clean teardown; otherwise NO. It is always called on a background queue.
FOUNDATION_EXPORT void ChainRun(void (^onEvent)(NSInteger kind, NSInteger stage, NSString* detail),
                                void (^completion)(BOOL haltedAtSptmCleanly));

NS_ASSUME_NONNULL_END