import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/events.pb.dart" show EventKindHistoryReset;
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/workspace/model/kind.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final historyWanted = Event<String>();

/// A tab that is not on screen, loaded ahead in the background, one at a
/// time, so switching to it never waits on its history. Not an agent's
/// tab whose deskd does not keep its conversation yet: reading that starts its
/// agent, so it waits until the tab is opened.
final historyAhead = Event<String>();

/// The tab a screen without a window (the phone's) has open.
final tabRead = Event<String>();

/// That screen closed its tab.
final tabLeft = Event<String>();

final reading = Store<String?>.accum((ctx) {
  ctx
    ..on(tabRead).set((tab) => tab)
    ..on(tabLeft).parallel((tab) async* {
      if (ctx.current == tab) {
        yield (_) => null;
      }
    });
  return null;
});

/// The turns before the first one loaded are wanted: the view nears its top,
/// or something looked for is not among those loaded.
final earlierWanted = Event<String>();

/// A trimmed tool call was opened. (tab, item)
final insideWanted = Event<(String, String)>();

/// How long after a failed load the tab on screen is asked for again.
final loadAgain = Store<Duration>.accum((_) => const Duration(seconds: 3));

/// Compared by identity: each change makes another map, and to compare two by
/// what is in them would read all that was said in every tab, for each word
/// that comes.
final transcripts = Store<IMap<String, Transcript>>.accum((ctx) {
  // Tabs whose earlier turns are on their way.
  final fetching = <String>{};

  /// Whether [tab] has something looked for in it that may lie further back.
  bool searched(String tab, Loaded loaded) =>
      (finding(ctx)[tab] ?? "").isNotEmpty ||
      switch (jumps(ctx)[tab]) {
        null => false,
        final item => !loaded.items.any((here) => here.id == item),
      };

  void seek() {
    for (final MapEntry(key: tab, :value) in ctx.current.entries) {
      if (value is Loaded && value.earlier && searched(tab, value)) {
        earlierWanted(ctx, tab);
      }
    }
  }

  void want(IMap<String, Transcript> now) {
    final snapshot = workspace(ctx);
    // What is being read comes first; the rest waits its turn behind it.
    final shown = {...snapshot.shownTabs, ?reading(ctx)};
    bool missing(String id) =>
        (snapshot.tab(id)?.kind.converses ?? false) &&
        now[id] is! Loading &&
        now[id] is! Loaded;
    for (final id in shown.where(missing)) {
      historyWanted(ctx, id);
    }
    final rest = snapshot.projects
        .expand((project) => project.tabs)
        .where((tab) => tab.readsAtRest)
        .map((tab) => tab.id)
        .where((id) => !shown.contains(id) && missing(id));
    for (final id in rest) {
      historyAhead(ctx, id);
    }
  }

  // The last turns are enough to show a tab; the rest comes when it is looked
  // at. Over a network, what is folded shut stays behind until it is opened.
  HistoryRequest page(String tab, {String before = ""}) => HistoryRequest(
    tabId: tab,
    paged: true,
    before: before,
    brief: remoteMachine(ctx) != null,
  );

  Stream<Edit<IMap<String, Transcript>>> load(String tab) async* {
    yield (now) => now.loading(tab);
    try {
      final history = await desk(ctx).claude
          .history(page(tab), options: Desk.patient);
      yield (now) => now.withHistory(tab, history);
      seek();
    } on Object catch (_) {
      final transcript = ctx.current[tab];
      if (transcript != null) {
        yield (now) => now.add(tab, transcript.refused);
      }
      bool looked() => shownTabs(ctx).contains(tab) || reading(ctx) == tab;
      if (!looked()) {
        return;
      }
      await Future<void>.delayed(loadAgain(ctx));
      if (looked() && ctx.current[tab] is Unloaded) {
        historyWanted(ctx, tab);
      }
    }
  }

  ctx
    ..on(incoming).parallel((event) async* {
      final next = ctx.current.applied(event);
      if (!identical(next, ctx.current)) {
        yield (_) => next;
      }
      final tab = event.claudeTab;
      if (event.kind is EventKindHistoryReset && tab != null) {
        historyWanted(ctx, tab);
      }
    })
    ..on(shownTabs).parallel((_) async* {
      final alive = workspace(ctx).projects
          .expand((project) => project.tabs)
          .map((tab) => tab.id)
          .toISet();
      final kept = ctx.current.removeWhere((id, _) => !alive.contains(id));
      if (kept.length != ctx.current.length) {
        yield (_) => kept;
      }
      want(kept);
    })
    ..on(reading).run((_) => want(ctx.current))
    // A tab that appears later (a seat loop opened, a tab opened on another
    // device) has its history loaded too, shown or not: a phone shows no
    // window, so waiting for the window would leave it empty.
    ..on(workspace).run((_) => want(ctx.current))
    ..on(linked).parallel((_) async* {
      final forgotten = ctx.current.map(
        (id, transcript) => MapEntry(id, transcript.forgotten),
      );
      yield (_) => forgotten;
      want(forgotten);
    })
    ..on(finding).run((_) => seek())
    ..on(jumps).run((_) => seek())
    ..on(earlierWanted).parallel((tab) async* {
      final now = ctx.current[tab];
      if (now is! Loaded || !now.earlier || !fetching.add(tab)) {
        return;
      }
      final before = now.items.first.id;
      try {
        final history = await desk(ctx).claude
            .history(page(tab, before: before), options: Desk.patient);
        final then = ctx.current[tab];
        if (then is Loaded && then.items.first.id == before) {
          yield (state) => state.add(tab, then.withEarlier(history));
        }
      } on Object catch (_) {
        return;
      } finally {
        fetching.remove(tab);
      }
      seek();
    })
    ..on(insideWanted).parallel((wanted) async* {
      final (tab, item) = wanted;
      try {
        final whole = await desk(ctx).claude
            .readItem(ReadItemRequest(tabId: tab, itemId: item));
        final then = ctx.current[tab];
        if (then != null) {
          yield (now) => now.add(tab, then.withWhole(whole.item));
        }
      } on Object catch (_) {
        // Asked for again when it is opened again.
        return;
      }
    })
    ..on(historyWanted).parallel(load)
    ..on(historyAhead).queue((tab) async* {
      final now = ctx.current[tab];
      if (now is! Loading && now is! Loaded) {
        yield* load(tab);
      }
    });
  return const IMapConst({});
}, equals: identical);
