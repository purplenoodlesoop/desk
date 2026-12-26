import "dart:async";
import "dart:typed_data";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/events.pb.dart"
    show EventKindShellExited, EventKindShellOutput;
import "package:desk/gen/desk/v1/shell.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flterm/flterm.dart";
import "package:material_ui/material_ui.dart";

final shellRead = Event<String>();
final shellSized = Event<String>();

final shells = Store<IMap<String, Feed>>.accum((ctx) {
  void send(String what, Future<Object?> Function(Desk desk) run) =>
      call(ctx, Call(what, run));

  TerminalController open(String tab) {
    void output(Uint8List bytes) => send(
      "type in the shell",
      (d) => d.shell.write(WriteRequest(tabId: tab, data: bytes)),
    );
    void resize(int columns, int rows) {
      send(
        "resize the shell",
        (d) => d.shell.resizeTerminal(
          ResizeTerminalRequest(tabId: tab, columns: columns, rows: rows),
        ),
      );
      shellSized(ctx, tab);
    }

    return TerminalController(
        config: const TerminalConfig(scrollbackMaxBytes: 8 * 1024 * 1024),
      )
      ..onOutput = output
      ..onResize = resize;
  }

  IMap<String, Feed> opened(IMap<String, Feed> now) {
    final snapshot = workspace(ctx);
    final wanted = snapshot.shownTabs.where(
      (id) =>
          snapshot.tab(id)?.kind == TabKind.TAB_KIND_SHELL &&
          !now.containsKey(id),
    );
    for (final id in wanted) {
      shellRead(ctx, id);
    }
    return wanted.fold(
      now,
      (feeds, id) =>
          feeds.add(id, Feed.reading(terminal: open(id), focus: FocusNode())),
    );
  }

  ctx
    ..on(shownTabs).parallel((_) async* {
      final alive = workspace(ctx).projects
          .expand((project) => project.tabs)
          .map((tab) => tab.id)
          .toISet();
      final gone = ctx.current.removeWhere((id, _) => alive.contains(id));
      for (final feed in gone.values) {
        feed.dispose();
      }
      final next = opened(
        ctx.current.removeWhere((id, _) => !alive.contains(id)),
      );
      if (gone.isNotEmpty || next.length != ctx.current.length) {
        yield (_) => next;
      }
    })
    ..on(incoming).parallel((event) async* {
      if (event.kind case EventKindShellOutput(:final shellOutput)) {
        final feed = ctx.current[shellOutput.tabId];
        switch (feed) {
          case Reading(:final pending):
            yield (now) => now.add(
              shellOutput.tabId,
              feed.copyWith(pending: pending.add(event)),
            );
          case Live(:final terminal):
            terminal.write(Uint8List.fromList(shellOutput.data));
          case null:
            break;
        }
      }
      if (event.kind case EventKindShellExited(:final shellExited)) {
        final feed = ctx.current[shellExited.tabId];
        if (feed is Live) {
          yield (now) => now.add(
            shellExited.tabId,
            feed.copyWith(exited: true, exitCode: shellExited.exitCode),
          );
        }
      }
    })
    ..on(linked).parallel((_) async* {
      for (final feed in ctx.current.values) {
        feed.dispose();
      }
      yield (_) => opened(const IMapConst({}));
    })
    ..on(shellRead).parallel((tab) async* {
      try {
        final read = await desk(ctx).shell.read(ReadRequest(tabId: tab));
        final feed = ctx.current[tab];
        if (feed is Reading) {
          yield (now) => now.add(tab, feed.copyWith(read: read).flushed);
        }
      } on Object catch (_) {
        return;
      }
    })
    ..on(shellSized).parallel((tab) async* {
      final feed = ctx.current[tab];
      if (feed is Reading && !feed.sized) {
        yield (now) => now.add(tab, feed.copyWith(sized: true).flushed);
      }
    })
    ..on(
      findTyped,
    ).run((typed) => ctx.current[typed.$1]?.controller.search.search(typed.$2))
    ..on(findClosed).run((tab) => ctx.current[tab]?.controller.search.clear())
    ..on(ctx.dispose).run((_) {
      for (final feed in ctx.current.values) {
        feed.dispose();
      }
    });
  return const IMapConst({});
});
