import "dart:async";
import "dart:math";

import "package:caffeine/caffeine.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/gen/desk/v1/events.pb.dart" as wire;
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/backoff.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/machine/store/remote.dart";
import "package:fixnum/fixnum.dart";
import "package:grpc/grpc.dart";

final connect = Event<int>(debugLabel: "connect");
final incoming = Event<wire.Event>(debugLabel: "incoming");
final linked = Event<void>(debugLabel: "linked");

/// Asks another machine whether the link still answers.
final checked = Event<void>(debugLabel: "checked");

/// How often a link that is up is checked: often while desk is in front,
/// seldom behind, where a phone pays for each.
final heartbeat = Store<Duration>.accum((ctx) {
  Duration every({required bool focused}) =>
      Duration(seconds: focused ? 15 : 60);
  ctx.on(windowFocused, (focused) async* {
    yield every(focused: focused);
  });
  return every(focused: windowFocused(ctx));
}, debugLabel: "heartbeat");

/// How long a check waits before the link counts as dead.
final patience = Store<Duration>.accum(
  (_) => const Duration(seconds: 5),
  debugLabel: "patience",
);

final link = Store<Link>.accum((ctx) {
  // A handler replaced by a newer attempt runs on to its next yield, so an
  // older attempt's wait must not dial over the newer one.
  var latest = 0;
  // The last event that came, and since when the link is down. What was told
  // only once since then is told again, but no news of long ago.
  var seen = Int64.ZERO;
  DateTime? lost;
  Timer? beat;

  void rest() => beat?.cancel();

  void watch() {
    rest();
    // This Mac's own deskd is a local socket, which never dies unheard.
    if (remoteMachine(ctx) != null) {
      beat = Timer(heartbeat(ctx), () => unawaited(checked(ctx)));
    }
  }

  ctx.on(connect, (attempt) async* {
    final mine = ++latest;
    rest();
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
      final after = [
        workspace.sequence,
        status.sequence,
      ].reduce((a, b) => a < b ? a : b);
      final stream = client.events.subscribe(
        wire.SubscribeRequest(
          afterSequence: after,
          seenSequence: _isRecent(lost) ? seen : Int64.ZERO,
        ),
      );
      lost = null;
      if (seen == Int64.ZERO) {
        seen = after;
      }
      yield const Link.up();
      watch();
      unawaited(linked(ctx));
      await for (final response in stream) {
        if (response.event.hasResync()) {
          unawaited(connect(ctx, 0));
          return;
        }
        if (response.event.sequence > seen) {
          seen = response.event.sequence;
        }
        await incoming(ctx, response.event);
      }
      throw const Failure.ended();
    } on Object catch (error) {
      if (mine != latest) {
        return;
      }
      rest();
      lost ??= DateTime.now();
      client.channel.redial();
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
      if (mine == latest) {
        unawaited(connect(ctx, attempt + 1));
      }
    }
  }, concurrency: Concurrency.restart);
  ctx
    ..on(checked, (_) async* {
      if (ctx.current is! Up) {
        return;
      }
      final mine = latest;
      final client = desk(ctx);
      try {
        await client.status.getStatus(
          GetStatusRequest(),
          options: CallOptions(timeout: patience(ctx)),
        );
        if (mine == latest) {
          watch();
        }
      } on Object catch (_) {
        if (mine == latest) {
          unawaited(connect(ctx, 0));
          client.channel.redial();
        }
      }
    }, concurrency: Concurrency.drop)
    // Back in front: what was missed behind is asked for at once, not at the
    // next beat or the next retry. A machine already known to be away stays
    // shown as away meanwhile.
    ..on(windowFocused, (focused) async* {
      if (!focused) {
        return;
      }
      switch (ctx.current) {
        case Up() when remoteMachine(ctx) != null:
          unawaited(checked(ctx));
        case Down():
          unawaited(connect(ctx, 1));
        case Up() || Connecting():
      }
    })
    ..on(ctx.dispose, (_) async* {
      latest++;
      rest();
    });
  unawaited(connect(ctx, 0));
  return const Link.connecting();
}, debugLabel: "link");

/// Whether the link was down for a short time only, if at all.
bool _isRecent(DateTime? lost) =>
    lost == null ||
    DateTime.now().difference(lost) < const Duration(minutes: 10);
