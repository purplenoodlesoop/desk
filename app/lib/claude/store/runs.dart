import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final runOutputWanted = Event<ReadRunOutputRequest>(
  debugLabel: "runOutputWanted",
);
final runStopped = Event<StopRunRequest>(debugLabel: "runStopped");

extension RunKey on ReadRunOutputRequest {
  String get key => "$tabId/$runId";
}

final runOutputs = Store<IMap<String, String>>.accum((ctx) {
  ctx
    ..on(runOutputWanted, (request) async* {
      try {
        final answer = await desk(ctx).claude.readRunOutput(request);
        final text = answer.truncated ? "…${answer.text}" : answer.text;
        if (ctx.current[request.key] != text) {
          yield ctx.current.add(request.key, text);
        }
      } on Object catch (error) {
        yield ctx.current.add(
          request.key,
          "The output could not be read. ${Failure.of(error).plain}",
        );
      }
    }, concurrency: Concurrency.parallel)
    ..on(runStopped, (request) async* {
      unawaited(
        call(ctx, Call("stop the run", (d) => d.claude.stopRun(request))),
      );
    });
  return const IMapConst({});
}, debugLabel: "runOutputs");
