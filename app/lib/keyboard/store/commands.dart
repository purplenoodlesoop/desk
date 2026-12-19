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
final aimed = Event<(Command, Aim)>(debugLabel: "aimed");
final agentOpened = Event<(String, Edge, Aim)>(debugLabel: "agentOpened");
final folderWanted = Event<void>(debugLabel: "folderWanted");
final projectAt = Event<int>(debugLabel: "projectAt");
final tabAt = Event<int>(debugLabel: "tabAt");
final escaped = Event<void>(debugLabel: "escaped");

final commands = Store<bool>.accum((ctx) {
  Project? focused() => workspace(ctx).focusedProject;

  Project? projectOf(Aim aim) => switch (aim) {
    AtFocus() => focused(),
    AtTab(:final tab) => workspace(ctx).projectOfTab(tab),
    AtCard(:final project) ||
    AtProject(:final project) => workspace(ctx).project(project),
  };

  String tabOf(Aim aim) => switch (aim) {
    AtTab(:final tab) => tab,
    _ => projectOf(aim)?.focusedTab ?? "",
  };

  void open(Aim aim, Edge? edge, void Function(OpenRequest request) what) {
    final project = projectOf(aim);
    if (project == null) {
      return;
    }
    final beside = tabOf(aim);
    final placement = edge == null || beside.isEmpty
        ? Placement(alone: Alone())
        : Placement(
            beside: Beside(tabId: beside, edge: edge),
          );
    if (!workspace(ctx).shownProjects.contains(project.id)) {
      unawaited(projectShown(ctx, project.id));
    }
    final request = OpenRequest(projectId: project.id, placement: placement);
    what(request);
    unawaited(tabOpened(ctx, request));
  }

  void claude(OpenRequest request) => request.newClaude = NewClaude();

  void shell(OpenRequest request) => request.newShell = NewShell();

  void card(Aim aim, Edge edge) {
    final project = projectOf(aim);
    unawaited(
      projectPlaced(ctx, switch ((aim, project)) {
        (AtProject(), final Project project) => OpenCardRequest(
          edge: edge,
          projectId: project.id,
        ),
        (_, final Project project) => OpenCardRequest(
          edge: edge,
          besideProjectId: project.id,
        ),
        (_, null) => OpenCardRequest(edge: edge),
      }),
    );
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

  void onTab(Aim aim, Future<void> Function(String tab) act) {
    final tab = tabOf(aim);
    if (tab.isNotEmpty) {
      unawaited(act(tab));
    }
  }

  void onProject(Aim aim, Future<void> Function(String project) act) {
    final project = projectOf(aim);
    if (project != null) {
      unawaited(act(project.id));
    }
  }

  void run(Command command, Aim aim) {
    switch (command) {
      case Command.addProject:
        unawaited(folderWanted(ctx));
      case Command.previousProject:
        stepProject(-1);
      case Command.nextProject:
        stepProject(1);
      case Command.cardRight:
        card(aim, Edge.EDGE_RIGHT);
      case Command.cardBelow:
        card(aim, Edge.EDGE_BELOW);
      case Command.closeCard:
        onProject(aim, (id) => cardClosed(ctx, id));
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
        onTab(aim, (tab) => tabZoomed(ctx, tab));
      case Command.zoomCard:
        onProject(aim, (id) => cardZoomed(ctx, id));
      case Command.hideTab:
        onTab(aim, (tab) => tabHidden(ctx, tab));
      case Command.closeTab:
        onTab(aim, (tab) => tabClosed(ctx, tab));
      case Command.palette:
        unawaited(paletteToggled(ctx, true));
      case Command.nextNeedingYou:
        unawaited(nextNeedingYou(ctx));
      case Command.sidebar:
        unawaited(sidebarSet(ctx, workspace(ctx).sidebar.toggled));
      case Command.theme:
        unawaited(appearanceCycled(ctx));
      case Command.find:
        onTab(aim, (tab) => findOpened(ctx, tab));
    }
  }

  ctx
    ..on(commanded, (command) async* {
      run(command, const Aim.focused());
    }, concurrency: Concurrency.queue)
    ..on(aimed, (aimed) async* {
      run(aimed.$1, aimed.$2);
    }, concurrency: Concurrency.queue)
    ..on(agentOpened, (agent) async* {
      final (id, edge, aim) = agent;
      open(aim, edge, (request) => request.newAgent = NewAgent(agentId: id));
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
