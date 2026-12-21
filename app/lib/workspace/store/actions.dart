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

final projectAdded = Event<String>(debugLabel: "projectAdded");
final projectRenamed = Event<(String, String)>(debugLabel: "projectRenamed");
final projectRemoved = Event<String>(debugLabel: "projectRemoved");
final projectsReordered = Event<IList<String>>(debugLabel: "projectsReordered");
final projectShown = Event<String>(debugLabel: "projectShown");
final projectHidden = Event<String>(debugLabel: "projectHidden");
final ratioDragged = Event<(String, double)>(debugLabel: "ratioDragged");
final nextNeedingYou = Event<void>(debugLabel: "nextNeedingYou");
final tabRevealed = Event<String>(debugLabel: "tabRevealed");
final sidebarSet = Event<Sidebar>(debugLabel: "sidebarSet");
final projectFolded = Event<(String, Folding)>(debugLabel: "projectFolded");

/// What the workspace does. On another machine a move of the window is made
/// through its tabs (see closingTab), since the window is this Mac's.
final workspaceActions = Store<bool>.accum((ctx) {
  void send(String what, Future<Object?> Function(Desk desk) run) =>
      unawaited(call(ctx, Call(what, run)));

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
    ..on(projectAdded, (folder) async* {
      send(
        "add the project",
        (d) => d.workspace.addProject(AddProjectRequest(folder: folder)),
      );
    })
    ..on(projectRenamed, (rename) async* {
      send(
        "rename the project",
        (d) => d.workspace.renameProject(
          RenameProjectRequest(projectId: rename.$1, name: rename.$2),
        ),
      );
    })
    ..on(projectRemoved, (id) async* {
      send(
        "remove the project",
        (d) => d.workspace.removeProject(RemoveProjectRequest(projectId: id)),
      );
    })
    ..on(projectsReordered, (ids) async* {
      send(
        "reorder the projects",
        (d) => d.workspace.reorderProjects(
          ReorderProjectsRequest(projectIds: ids),
        ),
      );
    })
    ..on(projectShown, (id) async* {
      if (remote) {
        final project = workspace(ctx).project(id);
        final tab = project == null ? null : showing(project);
        if (tab != null) {
          unawaited(tabFocused(ctx, tab));
        }
        return;
      }
      send(
        "show the project",
        (d) => d.workspace.showProject(ShowProjectRequest(projectId: id)),
      );
    })
    ..on(projectHidden, (id) async* {
      if (remote) {
        final snapshot = workspace(ctx);
        final tabs = snapshot.project(id)?.tabs.map((tab) => tab.id);
        for (final tab in (tabs ?? const <String>[]).where(
          snapshot.shownTabs.contains,
        )) {
          unawaited(tabHidden(ctx, tab));
        }
        return;
      }
      send(
        "hide the project's tabs",
        (d) => d.workspace.hideProject(HideProjectRequest(projectId: id)),
      );
    })
    ..on(ratioDragged, (drag) async* {
      if (remote) {
        unawaited(screen(ctx).fire(ratioDragged, drag));
        return;
      }
      send(
        "resize",
        (d) => d.workspace.resize(
          ResizeRequest(branchId: drag.$1, ratio: drag.$2),
        ),
      );
    }, concurrency: Concurrency.restart)
    ..on(nextNeedingYou, (_) async* {
      if (remote) {
        final next = workspace(ctx).projects
            .expand((project) => project.tabs)
            .where((tab) => tab.attention == Attention.ATTENTION_NEEDS_YOU)
            .firstOrNull;
        if (next != null) {
          unawaited(tabFocused(ctx, next.id));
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
    ..on(sidebarSet, (sidebar) async* {
      send(
        "change the sidebar",
        (d) => d.workspace.setSidebar(SetSidebarRequest(sidebar: sidebar)),
      );
    }, concurrency: Concurrency.queue)
    ..on(projectFolded, (fold) async* {
      send(
        "fold the project",
        (d) => d.workspace.foldProject(
          FoldProjectRequest(projectId: fold.$1, folding: fold.$2),
        ),
      );
    }, concurrency: Concurrency.queue)
    ..on(tabRevealed, (tab) async* {
      if (remote) {
        unawaited(tabFocused(ctx, tab));
        return;
      }
      send("show the tab", (d) => d.tabs.focus(FocusRequest(tabId: tab)));
    });
  return true;
}, debugLabel: "workspaceActions");
