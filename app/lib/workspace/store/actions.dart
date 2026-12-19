import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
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

final workspaceActions = Store<bool>.accum((ctx) {
  void send(String what, Future<Object?> Function(Desk desk) run) =>
      unawaited(call(ctx, Call(what, run)));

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
      send(
        "show the project",
        (d) => d.workspace.showProject(ShowProjectRequest(projectId: id)),
      );
    })
    ..on(projectHidden, (id) async* {
      send(
        "hide the project's tabs",
        (d) => d.workspace.hideProject(HideProjectRequest(projectId: id)),
      );
    })
    ..on(ratioDragged, (drag) async* {
      send(
        "resize",
        (d) => d.workspace.resize(
          ResizeRequest(branchId: drag.$1, ratio: drag.$2),
        ),
      );
    }, concurrency: Concurrency.restart)
    ..on(nextNeedingYou, (_) async* {
      send(
        "show the next tab that needs you",
        (d) => d.workspace.showNextNeedingYou(ShowNextNeedingYouRequest()),
      );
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
      send("show the tab", (d) => d.tabs.focus(FocusRequest(tabId: tab)));
    });
  return true;
}, debugLabel: "workspaceActions");
