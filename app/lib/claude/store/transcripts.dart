import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/model/kind.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final historyWanted = Event<String>(debugLabel: "historyWanted");

/// A tab that is not on screen, loaded ahead in the background, one at a
/// time, so switching to it never waits on its history. Not an agent's
/// tab whose deskd does not keep its conversation yet: reading that starts its
/// agent, so it waits until the tab is opened.
final historyAhead = Event<String>(debugLabel: "historyAhead");

/// The tab a screen without a window (the phone's) has open.
final tabRead = Event<String>(debugLabel: "tabRead");

/// That screen closed its tab.
final tabLeft = Event<String>(debugLabel: "tabLeft");

final reading = Store<String?>.accum((ctx) {
  ctx
    ..on(tabRead, (tab) async* {
      yield tab;
    })
    ..on(tabLeft, (tab) async* {
      if (ctx.current == tab) {
        yield null;
      }
    });
  return null;
}, debugLabel: "reading");

final transcripts = Store<IMap<String, Transcript>>.accum((ctx) {
  void want(IMap<String, Transcript> now) {
    final snapshot = workspace(ctx);
    // What is being read comes first; the rest waits its turn behind it.
    final shown = {...snapshot.shownTabs, ?reading(ctx)};
    bool missing(String id) =>
        (snapshot.tab(id)?.kind.converses ?? false) &&
        now[id] is! Loading &&
        now[id] is! Loaded;
    for (final id in shown.where(missing)) {
      unawaited(historyWanted(ctx, id));
    }
    final rest = snapshot.projects
        .expand((project) => project.tabs)
        .where((tab) => tab.readsAtRest)
        .map((tab) => tab.id)
        .where((id) => !shown.contains(id) && missing(id));
    for (final id in rest) {
      unawaited(historyAhead(ctx, id));
    }
  }

  Stream<IMap<String, Transcript>> load(String tab) async* {
    yield ctx.current.loading(tab);
    try {
      final history = await desk(ctx).claude
          .history(HistoryRequest(tabId: tab));
      yield ctx.current.withHistory(tab, history);
    } on Object catch (_) {
      final transcript = ctx.current[tab];
      if (transcript != null) {
        yield ctx.current.add(tab, transcript.forgotten);
      }
    }
  }

  ctx
    ..on(incoming, (event) async* {
      final next = ctx.current.applied(event);
      if (!identical(next, ctx.current)) {
        yield next;
      }
      final tab = event.claudeTab;
      if (event.hasHistoryReset() && tab != null) {
        unawaited(historyWanted(ctx, tab));
      }
    })
    ..on(shownTabs, (_) async* {
      final alive = workspace(ctx).projects
          .expand((project) => project.tabs)
          .map((tab) => tab.id)
          .toISet();
      final kept = ctx.current.removeWhere((id, _) => !alive.contains(id));
      if (kept.length != ctx.current.length) {
        yield kept;
      }
      want(kept);
    })
    ..on(reading, (_) async* {
      want(ctx.current);
    })
    // A tab that appears later (a seat loop opened, a tab opened on another
    // device) has its history loaded too, shown or not: a phone shows no
    // window, so waiting for the window would leave it empty.
    ..on(workspace, (_) async* {
      want(ctx.current);
    })
    ..on(linked, (_) async* {
      final forgotten = ctx.current.map(
        (id, transcript) => MapEntry(id, transcript.forgotten),
      );
      yield forgotten;
      want(forgotten);
    })
    ..on(historyWanted, load)
    ..on(historyAhead, (tab) async* {
      final now = ctx.current[tab];
      if (now is! Loading && now is! Loaded) {
        yield* load(tab);
      }
    }, concurrency: Concurrency.queue);
  return const IMapConst({});
}, debugLabel: "transcripts");
