import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final call = Event<Call>(debugLabel: "call");
final faulted = Event<Fault>(debugLabel: "faulted");
final faultCleared = Event<void>(debugLabel: "faultCleared");

final _lanes = {
  for (final lane in Lane.values) lane: Event<Call>(debugLabel: lane.name),
};

final fault = Store<Fault?>.accum((ctx) {
  Stream<Fault?> run(Call request) async* {
    final late = Timer(
      callPatience(ctx),
      () => unawaited(_lagged(ctx, request)),
    );
    try {
      await request.run(desk(ctx));
    } on Object catch (error) {
      request.failed?.call();
      yield Fault(what: request.what, failure: Failure.of(error));
      unawaited(faultCleared(ctx));
    } finally {
      late.cancel();
      unawaited(_ended(ctx, request));
    }
  }

  ctx.on(call, (request) async* {
    unawaited(_lanes[request.lane]!(ctx, request));
  }, concurrency: Concurrency.parallel);
  for (final lane in _lanes.values) {
    ctx.on(lane, run, concurrency: Concurrency.queue);
  }
  ctx
    ..on(faulted, (fault) async* {
      yield fault;
      unawaited(faultCleared(ctx));
    })
    ..on(faultCleared, (_) async* {
      await Future<void>.delayed(const Duration(seconds: 8));
      yield Fault.none;
    }, concurrency: Concurrency.restart);
  return Fault.none;
}, debugLabel: "fault");

final _lagged = Event<Call>(debugLabel: "lagged");
final _ended = Event<Call>(debugLabel: "ended");

/// How long a call may take before the owner hears of it.
final callPatience = Store<Duration>.accum(
  (_) => const Duration(seconds: 2),
  debugLabel: "callPatience",
);

/// The calls that take long. One may wait on a connection that died without a
/// word, so the link is asked whether it still answers.
final lagging = Store<IList<Call>>.accum((ctx) {
  ctx
    ..on(_lagged, (late) async* {
      yield ctx.current.add(late);
      unawaited(checked(ctx));
    })
    ..on(_ended, (done) async* {
      if (ctx.current.contains(done)) {
        yield ctx.current.remove(done);
      }
    });
  return const IListConst([]);
}, debugLabel: "lagging");
