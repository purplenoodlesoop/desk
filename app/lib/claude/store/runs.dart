import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final runOutputWanted = Event<ReadRunOutputRequest>();

/// The output of a run that goes on is on screen, and then no longer.
final runOutputOpened = Event<ReadRunOutputRequest>();
final runOutputClosed = Event<ReadRunOutputRequest>();
final runStopped = Event<StopRunRequest>();

extension RunKey on ReadRunOutputRequest {
  String get key => "$tabId/$runId";
}

extension on ReadRunOutputResponse {
  String get shown => truncated ? "…$text" : text;
}

final _printed =
    Event<({ReadRunOutputRequest request, ReadRunOutputResponse output})>();

final runOutputs = Store<IMap<String, String>>.accum((ctx) {
  final open = <ReadRunOutputRequest, StreamSubscription<Object?>?>{};
  void follow(ReadRunOutputRequest request) {
    unawaited(open[request]?.cancel());
    open[request] = desk(ctx).claude
        .watchRunOutput(
          WatchRunOutputRequest(tabId: request.tabId, runId: request.runId),
        )
        .listen(
          (told) => _printed(ctx, (request: request, output: told.output)),
          // A deskd from before this tells it once. After a break the output
          // comes again as soon as the machine is linked.
          onError: (Object error) => runOutputWanted(ctx, request),
          cancelOnError: true,
        );
  }

  ctx
    ..on(runOutputOpened).run(follow)
    ..on(runOutputClosed)
        .run((request) => unawaited(open.remove(request)?.cancel()))
    ..on(linked).run((_) => open.keys.toList().forEach(follow))
    ..on(ctx.dispose).run((_) {
      for (final one in open.values) {
        unawaited(one?.cancel());
      }
    })
    ..on(_printed)
        .set((told) => ctx.current.add(told.request.key, told.output.shown))
    ..on(runOutputWanted).parallel((request) async* {
      try {
        final answer = await desk(ctx).claude.readRunOutput(request);
        yield (now) => now.add(request.key, answer.shown);
      } on Object catch (error) {
        yield (now) => now.add(
          request.key,
          "The output could not be read. ${Failure.of(error).plain}",
        );
      }
    })
    ..on(runStopped).run(
      (request) =>
          call(ctx, Call("stop the run", (d) => d.claude.stopRun(request))),
    );
  return const IMapConst({});
});
