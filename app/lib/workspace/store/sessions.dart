import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final sessionsWanted = Event<String>(debugLabel: "sessionsWanted");

final sessions = Store<IMap<String, IList<SessionSummary>>>.accum((ctx) {
  ctx
    ..on(newTabToggled, (project) async* {
      unawaited(sessionsWanted(ctx, project));
    })
    ..on(paletteToggled, (open) async* {
      if (open) {
        for (final project in workspace(ctx).projects) {
          unawaited(sessionsWanted(ctx, project.id));
        }
      }
    })
    ..on(workspace, (snapshot) async* {
      for (final project in snapshot.projects) {
        if (project.tabs.isEmpty && !ctx.current.containsKey(project.id)) {
          unawaited(sessionsWanted(ctx, project.id));
        }
      }
    })
    ..on(sessionsWanted, (project) async* {
      try {
        final answer = await desk(ctx).claude
            .listSessions(ListSessionsRequest(projectId: project));
        yield ctx.current.add(
          project,
          answer.sessions.toIList().sort(
            (a, b) => b.lastModified.seconds.compareTo(a.lastModified.seconds),
          ),
        );
      } on Object catch (_) {
        return;
      }
    }, concurrency: Concurrency.parallel);
  return const IMapConst({});
}, debugLabel: "sessions");
