import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/palette/model/jump.dart";
import "package:desk/palette/model/matching.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

final paletteMoved = Event<int>(debugLabel: "paletteMoved");
final paletteChosen = Event<Jump?>(debugLabel: "paletteChosen");

final paletteQuery = Store<TextEditingController>.accum((ctx) {
  final field = TextEditingController();
  ctx
    ..on(paletteToggled, (_) async* {
      field.clear();
    })
    ..on(ctx.dispose, (_) async* {
      field.dispose();
    });
  return field;
}, debugLabel: "paletteQuery");

final paletteEntries = Store<IList<Jump>>.derive((source) {
  final snapshot = workspace(source);
  final known = sessions(source);
  final open = snapshot.projects
      .expand((project) => project.tabs)
      .map((tab) => tab.sessionId)
      .toSet();
  return IList<Jump>([
    for (final project in snapshot.projects) Jump.project(project),
    for (final project in snapshot.projects)
      for (final tab in project.tabs) Jump.tab(tab, project),
    for (final project in snapshot.projects)
      for (final session
          in known[project.id] ?? const IListConst<SessionSummary>([]))
        if (!open.contains(session.sessionId)) Jump.session(session, project),
    for (final command in Command.values)
      if (command != Command.palette) Jump.command(command),
  ]);
}, debugLabel: "paletteEntries");

final paletteSelection = Store<int>.accum((ctx) {
  ctx
    ..on(paletteToggled, (_) async* {
      yield 0;
    })
    ..on(paletteMoved, (step) async* {
      yield step == 0 ? 0 : ctx.current + step;
    })
    ..on(paletteChosen, (entry) async* {
      unawaited(paletteToggled(ctx, false));
      switch (entry) {
        case ProjectJump(:final project):
          unawaited(projectShown(ctx, project.id));
        case TabJump(:final tab):
          unawaited(tabRevealed(ctx, tab.id));
        case SessionJump(:final session, :final project):
          unawaited(
            tabOpened(
              ctx,
              OpenRequest(
                projectId: project.id,
                attachClaude: AttachClaude(sessionId: session.sessionId),
                placement: Placement(alone: Alone()),
              ),
            ),
          );
        case CommandJump(:final command):
          unawaited(commanded(ctx, command));
        case null:
          break;
      }
    });
  return 0;
}, debugLabel: "paletteSelection");

extension PaletteMatches on IList<Jump> {
  IList<Jump> forQuery(String query) => matching(query).take(12).toIList();
}
