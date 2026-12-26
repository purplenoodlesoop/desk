import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart" show WorkspaceSnapshot;
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/palette/model/jump.dart";
import "package:desk/palette/model/matching.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

final paletteMoved = Event<int>();
final paletteTyped = Event<String>();
final paletteChosen = Event<Jump?>();

final paletteQuery = Store<TextEditingController>.accum((ctx) {
  final field = TextEditingController();
  ctx
    ..on(paletteToggled).run((_) => field.clear())
    ..on(ctx.dispose).run((_) => field.dispose());
  return field;
});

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
});

/// What deskd found in every tab's conversation for the words typed, with
/// the words it was found for.
final paletteHits = Store<(String, IList<SearchHit>)>.accum((ctx) {
  ctx
    ..on(paletteTyped).restart((typed) async* {
      final query = typed.trim();
      if (query.length < _searchFrom) {
        yield (_) => (query, const IListConst<SearchHit>([]));
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 160));
      try {
        final found = await desk(ctx).claude
            .search(SearchRequest(query: query));
        yield (_) => (query, found.hits.toIList());
      } on Object catch (_) {
        return;
      }
    })
    ..on(paletteToggled).set((_) => ("", const IListConst<SearchHit>([])));
  return ("", const IListConst<SearchHit>([]));
});

/// Conversations are searched once this many letters are typed.
const _searchFrom = 2;

final paletteSelection = Store<int>.accum((ctx) {
  ctx
    ..on(paletteToggled).set((_) => 0)
    ..on(paletteMoved).set((step) => step == 0 ? 0 : ctx.current + step)
    ..on(paletteChosen).run((entry) {
      paletteToggled(ctx, false);
      switch (entry) {
        case ProjectJump(:final project):
          projectShown(ctx, project.id);
        case TabJump(:final tab):
          tabRevealed(ctx, tab.id);
        case SessionJump(:final session, :final project):
          tabOpened(
            ctx,
            OpenRequest(
              projectId: project.id,
              what: .attachClaude(AttachClaude(sessionId: session.sessionId)),
              placement: Placement(where: .alone(Alone())),
            ),
          );
        case CommandJump(:final command):
          commanded(ctx, command);
        case HitJump(:final hit):
          tabRevealed(ctx, hit.tabId);
          jumpWanted(ctx, (hit.tabId, hit.itemId));
        case null:
          break;
      }
    });
  return 0;
});

extension PaletteMatches on IList<Jump> {
  IList<Jump> forQuery(String query) => matching(query).take(12).toIList();
}

extension PaletteHits on WorkspaceSnapshot {
  /// The found messages of tabs that are still there, for [query] only.
  IList<Jump> hitsFor(
    String query,
    (String, IList<SearchHit>) found, {
    String machine = "",
  }) => found.$1 != query.trim()
      ? const IListConst([])
      : [
          for (final hit in found.$2)
            if (projectOfTab(hit.tabId) case final project?)
              if (project.tab(hit.tabId) case final tab?)
                Jump.hit(hit, tab, project, machine: machine),
        ].take(_hitsShown).toIList();
}

const _hitsShown = 8;
