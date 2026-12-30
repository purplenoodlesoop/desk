import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/app/appearance.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/workspace/model/folder_picker.dart";
import "package:desk/workspace/model/geometry.dart";
import "package:desk/workspace/model/kind.dart";
import "package:desk/workspace/model/neighbour.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:material_ui/material_ui.dart" hide Tab;

final commanded = Event<Command>();
final aimed = Event<(Command, Aim)>();
final agentOpened = Event<(String, Aim)>();
final folderWanted = Event<void>();
final projectAt = Event<int>();
final tabAt = Event<int>();
final escaped = Event<void>();

final commands = Store<bool>.accum((ctx) {
  Project? focused() => workspace(ctx).focusedProject;

  Project? projectOf(Aim aim) => switch (aim) {
    AtFocus() => focused(),
    AtTab(:final tab) => workspace(ctx).projectOfTab(tab),
    AtProject(:final project) => workspace(ctx).project(project),
  };

  String tabOf(Aim aim) => switch (aim) {
    AtTab(:final tab) => tab,
    AtFocus() => workspace(ctx).focusedTab,
    _ => projectOf(aim)?.focusedTab ?? "",
  };

  void open(Aim aim, Edge? edge, void Function(OpenRequest request) what) {
    final project = projectOf(aim);
    if (project == null) {
      return;
    }
    final beside = tabOf(aim);
    final placement = edge == null || beside.isEmpty
        ? Placement(where: .alone(Alone()))
        : Placement(
            where: .beside(Beside(tabId: beside, edge: edge)),
          );
    final request = OpenRequest(projectId: project.id, placement: placement);
    what(request);
    tabOpened(ctx, request);
  }

  void claude(OpenRequest request) => request.what = .newClaude(NewClaude());

  void shell(OpenRequest request) => request.what = .newShell(NewShell());

  void stepProject(int step) {
    final projects = workspace(ctx).projects;
    if (projects.isEmpty) {
      return;
    }
    final at = projects.indexWhere((p) => p.id == focused()?.id);
    projectShown(ctx, projects[(at + step) % projects.length].id);
  }

  void stepTab(int step) {
    final project = focused();
    final tabs = project?.listedTabs ?? const <Tab>[];
    if (project == null || tabs.isEmpty) {
      return;
    }
    final at = tabs.indexWhere((t) => t.id == project.focusedTab);
    tabFocused(ctx, tabs[(at + step) % tabs.length].id);
  }

  void neighbour(AxisDirection direction) {
    final snapshot = workspace(ctx);
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final target = snapshot
        .tabRects(view.physicalSize / view.devicePixelRatio)
        .neighbour(snapshot.focusedTab, direction);
    if (target != null) {
      tabRevealed(ctx, target);
    }
  }

  void stepShown(int step) {
    final snapshot = workspace(ctx);
    final shown = snapshot.shownTabs;
    if (shown.length > 1) {
      final at = shown.indexOf(snapshot.focusedTab);
      tabRevealed(ctx, shown[(at + step) % shown.length]);
    }
  }

  void onTab(Aim aim, Future<void> Function(String tab) act) {
    final tab = tabOf(aim);
    if (tab.isNotEmpty) {
      unawaited(act(tab));
    }
  }

  void run(Command command, Aim aim) {
    switch (command) {
      case Command.addProject:
        folderWanted(ctx);
      case Command.previousProject:
        stepProject(-1);
      case Command.nextProject:
        stepProject(1);
      case Command.newClaude:
        open(aim, null, claude);
      case Command.newShell:
        open(aim, null, shell);
      case Command.claudeRight:
        open(aim, Edge.EDGE_RIGHT, claude);
      case Command.claudeBelow:
        open(aim, Edge.EDGE_BELOW, claude);
      case Command.shellRight:
        open(aim, Edge.EDGE_RIGHT, shell);
      case Command.shellBelow:
        open(aim, Edge.EDGE_BELOW, shell);
      case Command.fork:
        onTab(aim, (tab) async {
          if (workspace(ctx).tab(tab)?.kind.converses ?? false) {
            await tabForked(ctx, (tab, "")).settled;
          }
        });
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
      case Command.focusNext:
        stepShown(1);
      case Command.focusPrevious:
        stepShown(-1);
      case Command.zoomTab:
        onTab(aim, (tab) => tabZoomed(ctx, tab).settled);
      case Command.hideTab:
        onTab(aim, (tab) => tabHidden(ctx, tab).settled);
      case Command.closeTab:
        onTab(aim, (tab) => tabClosed(ctx, tab).settled);
      case Command.palette:
        paletteToggled(ctx, true);
      case Command.sidebar:
        sidebarSet(ctx, workspace(ctx).sidebar.toggled);
      case Command.theme:
        appearanceCycled(ctx);
      case Command.find:
        onTab(aim, (tab) => findOpened(ctx, tab).settled);
      case Command.shortcuts:
        shortcutsToggled(ctx, !shortcutsOpen(ctx));
    }
  }

  ctx
    ..on(commanded).run((command) => run(command, const Aim.focused()))
    ..on(aimed).run((aimed) => run(aimed.$1, aimed.$2))
    ..on(agentOpened).run((agent) {
      final (id, aim) = agent;
      open(
        aim,
        null,
        (request) => request.what = .newAgent(NewAgent(agentId: id)),
      );
    })
    ..on(folderWanted).drop((_) async* {
      if (remoteMachine(ctx) != null) {
        folderAsked(ctx, true);
        return;
      }
      final folder = await const FolderPicker().pick();
      if (folder != null) {
        projectAdded(ctx, folder);
      }
    })
    ..on(projectAt).run((index) {
      final projects = workspace(ctx).projects;
      if (index < projects.length) {
        projectShown(ctx, projects[index].id);
      }
    })
    ..on(escaped).run((_) {
      final tab = workspace(ctx).focusedTab;
      if (transcripts(ctx)[tab]?.known?.duringTurn ?? false) {
        interrupted(ctx, tab);
      }
    })
    ..on(tabAt).run((index) {
      final tabs = focused()?.listedTabs ?? const <Tab>[];
      if (index < tabs.length) {
        tabFocused(ctx, tabs[index].id);
      }
    });
  return true;
});
