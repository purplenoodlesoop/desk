import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/store/desk.dart";

final call = Event<Call>(debugLabel: "call");
final faulted = Event<Fault>(debugLabel: "faulted");
final faultCleared = Event<void>(debugLabel: "faultCleared");

final fault = Store<Fault?>.accum((ctx) {
  ctx
    ..on(call, (request) async* {
      try {
        await request.run(desk(ctx));
      } on Object catch (error) {
        yield Fault(what: request.what, failure: Failure.of(error));
        unawaited(faultCleared(ctx));
      }
    }, concurrency: Concurrency.queue)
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
