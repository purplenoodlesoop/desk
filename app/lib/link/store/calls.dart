import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final call = Event<Call>();
final faulted = Event<Fault>();
final faultCleared = Event<void>();

final _lanes = {
  for (final lane in Lane.values) lane: Event<Call>(debugLabel: lane.name),
};

final fault = Store<Fault?>.accum((ctx) {
  Stream<Edit<Fault?>> run(Call request) async* {
    final late = Timer(callPatience(ctx), () => _lagged(ctx, request));
    try {
      await request.run(desk(ctx));
    } on Object catch (error) {
      request.failed?.call();
      yield (_) => Fault(what: request.what, failure: Failure.of(error));
      faultCleared(ctx);
    } finally {
      late.cancel();
      _ended(ctx, request);
    }
  }

  ctx.on(call).run((request) => _lanes[request.lane]!(ctx, request));
  for (final lane in _lanes.values) {
    ctx.on(lane).queue(run);
  }
  ctx
    ..on(faulted).parallel((fault) async* {
      yield (_) => fault;
      faultCleared(ctx);
    })
    ..on(faultCleared).restart((_) async* {
      await Future<void>.delayed(const Duration(seconds: 8));
      yield (_) => Fault.none;
    });
  return Fault.none;
});

final _lagged = Event<Call>(debugLabel: "lagged");
final _ended = Event<Call>(debugLabel: "ended");

/// How long a call may take before the owner hears of it.
final callPatience = Store<Duration>.accum((_) => const Duration(seconds: 2));

/// The calls that take long. One may wait on a connection that died without a
/// word, so the link is asked whether it still answers.
final lagging = Store<IList<Call>>.accum((ctx) {
  ctx
    ..on(_lagged).parallel((late) async* {
      yield (now) => now.add(late);
      checked(ctx);
    })
    ..on(_ended).parallel((done) async* {
      if (ctx.current.contains(done)) {
        yield (now) => now.remove(done);
      }
    });
  return const IListConst([]);
});

/// Something besides a call began to go to the machine, 1, or is there, -1.
final carried = Event<int>();

/// How much is on its way to the machine now.
final underway = Store<int>.accum((ctx) {
  ctx
    ..on(call).parallel((_) async* {
      yield (now) => now + 1;
    })
    ..on(_ended).parallel((_) async* {
      yield (now) => now - 1;
    })
    ..on(carried).parallel((change) async* {
      yield (now) => now + change;
    });
  return 0;
});
