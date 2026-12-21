import "dart:async";
import "dart:math";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/events.pb.dart" as wire;
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/backoff.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/desk.dart";

final connect = Event<int>(debugLabel: "connect");
final incoming = Event<wire.Event>(debugLabel: "incoming");
final linked = Event<void>(debugLabel: "linked");

final link = Store<Link>.accum((ctx) {
  ctx.on(connect, (attempt) async* {
    if (attempt == 0) {
      yield const Link.connecting();
    }
    final client = desk(ctx);
    try {
      final workspace = await client.workspace.get(GetRequest());
      final status = await client.status.getStatus(GetStatusRequest());
      await incoming(
        ctx,
        wire.Event(
          sequence: workspace.sequence,
          workspace: workspace.workspace,
        ),
      );
      await incoming(
        ctx,
        wire.Event(sequence: status.sequence, status: status.status),
      );
      final stream = client.events.subscribe(
        wire.SubscribeRequest(
          afterSequence: [
            workspace.sequence,
            status.sequence,
          ].reduce((a, b) => a < b ? a : b),
        ),
      );
      yield const Link.up();
      unawaited(linked(ctx));
      await for (final response in stream) {
        if (response.event.hasResync()) {
          unawaited(connect(ctx, 0));
          return;
        }
        await incoming(ctx, response.event);
      }
      throw const Failure.ended();
    } on Object catch (error) {
      final wait = min(attempt, 4).backoff;
      final failure = Failure.of(error);
      final now = DateTime.now();
      final since = switch (ctx.current) {
        Down(:final since) => since,
        _ => now,
      };
      yield Link.down(
        reason: failure.reasonAfter(now.difference(since)),
        detail: failure.technical,
        retryAt: now.add(wait),
        since: since,
      );
      await Future<void>.delayed(wait);
      unawaited(connect(ctx, attempt + 1));
    }
  }, concurrency: Concurrency.restart);
  unawaited(connect(ctx, 0));
  return const Link.connecting();
}, debugLabel: "link");
