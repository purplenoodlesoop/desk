import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final projectAdded = Event<String>();
final projectRenamed = Event<(String, String)>();
final projectRemoved = Event<String>();
final projectsReordered = Event<IList<String>>();
final projectShown = Event<String>();
final projectHidden = Event<String>();
final ratioDragged = Event<(String, double)>();
final nextNeedingYou = Event<void>();
final tabRevealed = Event<String>();
final sidebarSet = Event<Sidebar>();
final projectFolded = Event<(String, Folding)>();

/// What the workspace does. On another machine a move of the window is made
/// through its tabs (see closingTab), since the window is this Mac's.
final workspaceActions = Store<bool>.accum((ctx) {
  void send(String what, Future<Object?> Function(Desk desk) run) =>
      call(ctx, Call(what, run));

  final remote = screen(ctx).machine != null;

  /// The tab a project shows with: its last focused tab when on screen, else
  /// one of its tabs on screen, else its last focused tab.
  String? showing(Project project) {
    final shown = workspace(ctx).shownTabs;
    final on = project.tabs.map((tab) => tab.id).where(shown.contains);
    if (on.contains(project.focusedTab)) {
      return project.focusedTab;
    }
    return on.firstOrNull ??
        (project.focusedTab.isEmpty
            ? project.tabs.firstOrNull?.id
            : project.focusedTab);
  }

  ctx
    ..on(projectAdded).run(
      (folder) => send(
        "add the project",
        (d) => d.workspace.addProject(AddProjectRequest(folder: folder)),
      ),
    )
    ..on(projectRenamed).run(
      (rename) => send(
        "rename the project",
        (d) => d.workspace.renameProject(
          RenameProjectRequest(projectId: rename.$1, name: rename.$2),
        ),
      ),
    )
    ..on(projectRemoved).run(
      (id) => send(
        "remove the project",
        (d) => d.workspace.removeProject(RemoveProjectRequest(projectId: id)),
      ),
    )
    ..on(projectsReordered).run(
      (ids) => send(
        "reorder the projects",
        (d) => d.workspace.reorderProjects(
          ReorderProjectsRequest(projectIds: ids),
        ),
      ),
    )
    ..on(projectShown).run((id) {
      if (remote) {
        final project = workspace(ctx).project(id);
        final tab = project == null ? null : showing(project);
        if (tab != null) {
          tabFocused(ctx, tab);
        }
        return;
      }
      send(
        "show the project",
        (d) => d.workspace.showProject(ShowProjectRequest(projectId: id)),
      );
    })
    ..on(projectHidden).run((id) {
      if (remote) {
        final snapshot = workspace(ctx);
        final tabs = snapshot.project(id)?.tabs.map((tab) => tab.id);
        for (final tab in (tabs ?? const <String>[]).where(
          snapshot.shownTabs.contains,
        )) {
          tabHidden(ctx, tab);
        }
        return;
      }
      send(
        "hide the project's tabs",
        (d) => d.workspace.hideProject(HideProjectRequest(projectId: id)),
      );
    })
    ..on(ratioDragged).run((drag) {
      if (remote) {
        screen(ctx).fire(ratioDragged, drag);
        return;
      }
      send(
        "resize",
        (d) => d.workspace.resize(
          ResizeRequest(branchId: drag.$1, ratio: drag.$2),
        ),
      );
    })
    ..on(nextNeedingYou).run((_) {
      if (remote) {
        final next = workspace(ctx).projects
            .expand((project) => project.tabs)
            .where((tab) => tab.attention == Attention.ATTENTION_NEEDS_YOU)
            .firstOrNull;
        if (next != null) {
          tabFocused(ctx, next.id);
        }
        return;
      }
      send("show the next tab that needs you", (d) async {
        final next = await d.workspace.showNextNeedingYou(
          ShowNextNeedingYouRequest(),
        );
        return next;
      });
    })
    ..on(sidebarSet).run(
      (sidebar) => send(
        "change the sidebar",
        (d) => d.workspace.setSidebar(SetSidebarRequest(sidebar: sidebar)),
      ),
    )
    ..on(projectFolded).run(
      (fold) => send(
        "fold the project",
        (d) => d.workspace.foldProject(
          FoldProjectRequest(projectId: fold.$1, folding: fold.$2),
        ),
      ),
    )
    ..on(tabRevealed).run((tab) {
      if (remote) {
        tabFocused(ctx, tab);
        return;
      }
      send("show the tab", (d) => d.tabs.focus(FocusRequest(tabId: tab)));
    });
  return true;
});
