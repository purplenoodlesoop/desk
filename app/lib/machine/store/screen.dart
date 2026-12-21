import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/model/remote_tab.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/tree.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";

/// Where a machine's tabs go on screen. The window is this Mac's, kept by its
/// deskd: a tab of another machine sits there under its remote leaf, so every
/// move of the window a machine makes is made in this Mac's scope.
final class Screen {
  const Screen.here() : machine = null, toWindow = null;

  const Screen.remote({
    required String this.machine,
    required Future<void> Function<T>(Event<T> event, T value) this.toWindow,
  });

  /// The machine whose scope this is, or null on this Mac.
  final String? machine;

  /// Fires an event in this Mac's scope.
  final Future<void> Function<T>(Event<T> event, T value)? toWindow;

  /// The window's name for [tab] of [project].
  String leaf(String project, String tab) => switch (machine) {
    null => tab,
    final machine => (machine: machine, project: project, tab: tab).leaf,
  };

  /// Fires [event] in this Mac's scope, where the window is.
  Future<void> fire<T>(Event<T> event, T value) =>
      toWindow?.call(event, value) ?? Future.value();
}

final screen = Store<Screen>.accum(
  (_) => const Screen.here(),
  debugLabel: "screen",
);

/// This Mac's window, sent to every other machine's scope as it changes.
final screenShown = Event<WindowLayout>(debugLabel: "screenShown");

final screenWindow = Store<WindowLayout>.accum((ctx) {
  ctx.on(screenShown, (window) async* {
    yield window;
  });
  return WindowLayout();
}, debugLabel: "screenWindow");

/// Hands this Mac's window to every other machine, so each draws its own tabs
/// in it and knows which of them are seen.
final screenFeed = Store<WindowLayout?>.accum((ctx) {
  WindowLayout feed() {
    final window = workspace(ctx).window;
    for (final machine in machines(ctx)) {
      if (machine case Remote(:final scope)) {
        unawaited(scope.fire(screenShown, window));
      }
    }
    return window;
  }

  ctx
    ..on(workspace, (snapshot) async* {
      if (snapshot.window != ctx.current) {
        yield feed();
      }
    })
    ..on(machines, (_) async* {
      yield feed();
    });
  return feed();
}, debugLabel: "screenFeed");

/// A tab of this machine closed while this Mac's window still shows it, by a
/// program or on the machine itself, leaves the window once the machine
/// answers without it for a few seconds; an offline machine keeps its tabs.
final screenTidy = Store<bool>.accum((ctx) {
  Iterable<String> stale() sync* {
    final machine = screen(ctx).machine;
    final window = screenWindow(ctx);
    if (machine == null || link(ctx) is! Up || !window.hasRoot()) {
      return;
    }
    final own = deskWorkspace(ctx);
    for (final leaf in window.root.leaves) {
      if (remoteTabOf(leaf) case (machine: final at, :final tab, project: _)
          when at == machine && own.tab(tab) == null) {
        yield leaf;
      }
    }
  }

  ctx.on(workspace, (_) async* {
    if (stale().isEmpty) {
      return;
    }
    await Future<void>.delayed(const Duration(seconds: 3));
    for (final leaf in stale().toList()) {
      unawaited(screen(ctx).fire(tabUnsplit, leaf));
    }
  }, concurrency: Concurrency.drop);
  return true;
}, debugLabel: "screenTidy");
