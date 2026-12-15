import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/workspace/model/folder_picker.dart";
import "package:desk/workspace/model/geometry.dart";
import "package:desk/workspace/model/neighbour.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:material_ui/material_ui.dart" hide Tab;

final commanded = Event<Command>(debugLabel: "commanded");
final folderWanted = Event<void>(debugLabel: "folderWanted");
final projectAt = Event<int>(debugLabel: "projectAt");
final tabAt = Event<int>(debugLabel: "tabAt");
final escaped = Event<void>(debugLabel: "escaped");

final commands = Store<bool>.accum((ctx) {
  Project? focused() => workspace(ctx).focusedProject;

  void open(OpenRequest_What what, Edge? edge) {
    final project = focused();
    if (project == null) {
      return;
    }
    final beside = project.focusedTab;
    final placement = edge == null || beside.isEmpty
        ? Placement(alone: Alone())
        : Placement(
            beside: Beside(tabId: beside, edge: edge),
          );
    final request = OpenRequest(projectId: project.id, placement: placement);
    switch (what) {
      case OpenRequest_What.newShell:
        request.newShell = NewShell();
      case OpenRequest_What.newClaude ||
          OpenRequest_What.attachClaude ||
          OpenRequest_What.newAgent ||
          OpenRequest_What.notSet:
        request.newClaude = NewClaude();
    }
    unawaited(tabOpened(ctx, request));
  }

  void stepProject(int step) {
    final projects = workspace(ctx).projects;
    if (projects.isEmpty) {
      return;
    }
    final at = projects.indexWhere((p) => p.id == focused()?.id);
    unawaited(projectShown(ctx, projects[(at + step) % projects.length].id));
  }

  void stepTab(int step) {
    final project = focused();
    if (project == null || project.tabs.isEmpty) {
      return;
    }
    final at = project.tabs.indexWhere((t) => t.id == project.focusedTab);
    unawaited(
      tabFocused(ctx, project.tabs[(at + step) % project.tabs.length].id),
    );
  }

  void neighbour(AxisDirection direction) {
    final snapshot = workspace(ctx);
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final target = snapshot
        .tabRects(view.physicalSize / view.devicePixelRatio)
        .neighbour(snapshot.focusedTab, direction);
    if (target != null) {
      unawaited(tabRevealed(ctx, target));
    }
  }

  void onFocusedTab(Future<void> Function(String tab) act) {
    final tab = workspace(ctx).focusedTab;
    if (tab.isNotEmpty) {
      unawaited(act(tab));
    }
  }

  void onFocusedProject(Future<void> Function(String project) act) {
    final project = focused();
    if (project != null) {
      unawaited(act(project.id));
    }
  }

  ctx
    ..on(commanded, (command) async* {
      switch (command) {
        case Command.addProject:
          unawaited(folderWanted(ctx));
        case Command.previousProject:
          stepProject(-1);
        case Command.nextProject:
          stepProject(1);
        case Command.cardRight:
          unawaited(cardOpened(ctx, Edge.EDGE_RIGHT));
        case Command.cardBelow:
          unawaited(cardOpened(ctx, Edge.EDGE_BELOW));
        case Command.closeCard:
          onFocusedProject((id) => cardClosed(ctx, id));
        case Command.newClaude:
          open(OpenRequest_What.newClaude, null);
        case Command.newShell:
          open(OpenRequest_What.newShell, null);
        case Command.claudeRight:
          open(OpenRequest_What.newClaude, Edge.EDGE_RIGHT);
        case Command.claudeBelow:
          open(OpenRequest_What.newClaude, Edge.EDGE_BELOW);
        case Command.shellRight:
          open(OpenRequest_What.newShell, Edge.EDGE_RIGHT);
        case Command.shellBelow:
          open(OpenRequest_What.newShell, Edge.EDGE_BELOW);
        case Command.previousTab:
          stepTab(-1);
        case Command.nextTab:
          stepTab(1);
        case Command.focusLeft:
          neighbour(AxisDirection.left);
        case Command.focusRight:
          neighbour(AxisDirection.right);
        case Command.focusUp:
          neighbour(AxisDirection.up);
        case Command.focusDown:
          neighbour(AxisDirection.down);
        case Command.zoomTab:
          onFocusedTab((tab) => tabZoomed(ctx, tab));
        case Command.zoomCard:
          onFocusedProject((id) => cardZoomed(ctx, id));
        case Command.closeTab:
          onFocusedTab((tab) => tabClosed(ctx, tab));
        case Command.palette:
          unawaited(paletteToggled(ctx, true));
        case Command.nextNeedingYou:
          unawaited(nextNeedingYou(ctx));
        case Command.sidebar:
          unawaited(sidebarSet(ctx, workspace(ctx).sidebar.toggled));
        case Command.find:
          onFocusedTab((tab) => findOpened(ctx, tab));
      }
    }, concurrency: Concurrency.queue)
    ..on(folderWanted, (_) async* {
      final folder = await const FolderPicker().pick();
      if (folder != null) {
        unawaited(projectAdded(ctx, folder));
      }
    }, concurrency: Concurrency.drop)
    ..on(projectAt, (index) async* {
      final projects = workspace(ctx).projects;
      if (index < projects.length) {
        unawaited(projectShown(ctx, projects[index].id));
      }
    })
    ..on(escaped, (_) async* {
      final tab = workspace(ctx).focusedTab;
      if (transcripts(ctx)[tab]?.known?.duringTurn ?? false) {
        unawaited(interrupted(ctx, tab));
      }
    })
    ..on(tabAt, (index) async* {
      final tabs = focused()?.tabs ?? const <Tab>[];
      if (index < tabs.length) {
        unawaited(tabFocused(ctx, tabs[index].id));
      }
    });
  return true;
}, debugLabel: "commands");
