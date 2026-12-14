import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final historyWanted = Event<String>(debugLabel: "historyWanted");

final transcripts = Store<IMap<String, Transcript>>.accum((ctx) {
  void want(IMap<String, Transcript> now) {
    final snapshot = workspace(ctx);
    for (final id in snapshot.shownTabs) {
      final kind = snapshot.tab(id)?.kind;
      if (kind == TabKind.TAB_KIND_CLAUDE && now[id] is! Loading) {
        if (now[id] is! Loaded) {
          unawaited(historyWanted(ctx, id));
        }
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
    ..on(linked, (_) async* {
      final forgotten = ctx.current.map(
        (id, transcript) => MapEntry(id, transcript.forgotten),
      );
      yield forgotten;
      want(forgotten);
    })
    ..on(historyWanted, (tab) async* {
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
    });
  return const IMapConst({});
}, debugLabel: "transcripts");
