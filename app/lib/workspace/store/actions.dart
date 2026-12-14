import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final projectAdded = Event<String>(debugLabel: "projectAdded");
final projectRenamed = Event<(String, String)>(debugLabel: "projectRenamed");
final projectRemoved = Event<String>(debugLabel: "projectRemoved");
final projectsReordered = Event<IList<String>>(debugLabel: "projectsReordered");
final projectShown = Event<String>(debugLabel: "projectShown");
final cardOpened = Event<Edge>(debugLabel: "cardOpened");
final projectPlaced = Event<OpenCardRequest>(debugLabel: "projectPlaced");
final cardClosed = Event<String>(debugLabel: "cardClosed");
final cardFocused = Event<String>(debugLabel: "cardFocused");
final cardZoomed = Event<String>(debugLabel: "cardZoomed");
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
    ..on(cardOpened, (edge) async* {
      send(
        "open a project card",
        (d) => d.workspace.openCard(OpenCardRequest(edge: edge)),
      );
    })
    ..on(projectPlaced, (request) async* {
      send(
        "open the project beside a card",
        (d) => d.workspace.openCard(request),
      );
    })
    ..on(cardClosed, (id) async* {
      send(
        "close the project card",
        (d) => d.workspace.closeCard(CloseCardRequest(projectId: id)),
      );
    })
    ..on(cardFocused, (id) async* {
      send(
        "focus the project card",
        (d) => d.workspace.focusCard(FocusCardRequest(projectId: id)),
      );
    })
    ..on(cardZoomed, (id) async* {
      send(
        "zoom the project card",
        (d) => d.workspace.zoomCard(ZoomCardRequest(projectId: id)),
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
      final project = workspace(ctx).projectOfTab(tab);
      if (project == null) {
        return;
      }
      send("show the tab", (d) async {
        await d.workspace.showProject(
          ShowProjectRequest(projectId: project.id),
        );
        return d.tabs.focus(FocusRequest(tabId: tab));
      });
    });
  return true;
}, debugLabel: "workspaceActions");
