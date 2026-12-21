import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final tabOpened = Event<OpenRequest>(debugLabel: "tabOpened");
final tabClosed = Event<String>(debugLabel: "tabClosed");
final tabsReordered = Event<(String, IList<String>)>(
  debugLabel: "tabsReordered",
);
final tabFocused = Event<String>(debugLabel: "tabFocused");
final tabSplit = Event<(String, String, Edge)>(debugLabel: "tabSplit");
final tabUnsplit = Event<String>(debugLabel: "tabUnsplit");
final tabHidden = Event<String>(debugLabel: "tabHidden");
final tabZoomed = Event<String>(debugLabel: "tabZoomed");
final tabRenamed = Event<(String, String)>(debugLabel: "tabRenamed");
final closeLapsed = Event<void>(debugLabel: "closeLapsed");

/// What tabs do. A move of the window is made by this Mac's deskd, which
/// keeps the window: from another machine's scope it goes there under the
/// tab's remote leaf, and the machine is told of a focus only so it knows
/// each project's last focused tab.
final closingTab = Store<String?>.accum((ctx) {
  void send(String what, Future<Object?> Function(Desk desk) run) =>
      unawaited(call(ctx, Call(what, run)));

  final at = screen(ctx);

  String leafOf(String tab) =>
      at.leaf(deskWorkspace(ctx).projectOfTab(tab)?.id ?? "", tab);

  void onWindow(Event<String> event, String tab, void Function() here) {
    if (at.machine == null) {
      here();
    } else {
      unawaited(at.fire(event, leafOf(tab)));
    }
  }

  void opened(OpenRequest request) {
    final placement = request.placement;
    final offscreen = request.deepCopy()
      ..placement = Placement(offscreen: Offscreen());
    send("open the tab", (d) async {
      final tab = (await d.tabs.open(offscreen)).tabId;
      final leaf = at.leaf(request.projectId, tab);
      await (placement.hasBeside()
          ? at.fire(tabSplit, (
              leaf,
              leafOf(placement.beside.tabId),
              placement.beside.edge,
            ))
          : at.fire(tabFocused, leaf));
      return tab;
    });
  }

  ctx
    ..on(tabOpened, (request) async* {
      if (at.machine == null || request.placement.hasOffscreen()) {
        send("open the tab", (d) => d.tabs.open(request));
      } else {
        opened(request);
      }
    })
    ..on(tabClosed, (tab) async* {
      final confirmed = ctx.current == tab;
      try {
        final answer = await desk(ctx).tabs
            .close(CloseRequest(tabId: tab, duringTurnConfirmed: confirmed));
        if (answer.needsConfirmation && !confirmed) {
          yield tab;
          unawaited(closeLapsed(ctx));
        } else {
          yield null;
          if (at.machine != null) {
            unawaited(at.fire(tabUnsplit, leafOf(tab)));
          }
        }
      } on Object catch (error) {
        yield null;
        unawaited(
          faulted(
            ctx,
            Fault(what: "close the tab", failure: Failure.of(error)),
          ),
        );
      }
    }, concurrency: Concurrency.drop)
    ..on(closeLapsed, (_) async* {
      await Future<void>.delayed(const Duration(seconds: 3));
      yield null;
    }, concurrency: Concurrency.restart)
    ..on(tabsReordered, (order) async* {
      send(
        "reorder the tabs",
        (d) => d.tabs.reorder(
          ReorderRequest(projectId: order.$1, tabIds: order.$2),
        ),
      );
    })
    ..on(tabFocused, (tab) async* {
      send("focus the tab", (d) => d.tabs.focus(FocusRequest(tabId: tab)));
      if (at.machine != null) {
        unawaited(at.fire(tabFocused, leafOf(tab)));
      }
    })
    ..on(tabSplit, (split) async* {
      final (tab, target, edge) = split;
      if (at.machine != null) {
        unawaited(at.fire(tabSplit, (leafOf(tab), leafOf(target), edge)));
        return;
      }
      send(
        "split the tab",
        (d) => d.tabs.splitInto(
          SplitIntoRequest(tabId: tab, targetTabId: target, edge: edge),
        ),
      );
    })
    ..on(tabUnsplit, (tab) async* {
      onWindow(
        tabUnsplit,
        tab,
        () => send(
          "unsplit the tab",
          (d) => d.tabs.unsplit(UnsplitRequest(tabId: tab)),
        ),
      );
    })
    ..on(tabHidden, (tab) async* {
      onWindow(
        tabHidden,
        tab,
        () => send("hide the tab", (d) => d.tabs.hide(HideRequest(tabId: tab))),
      );
    })
    ..on(tabZoomed, (tab) async* {
      onWindow(
        tabZoomed,
        tab,
        () => send("zoom the tab", (d) => d.tabs.zoom(ZoomRequest(tabId: tab))),
      );
    })
    ..on(tabRenamed, (rename) async* {
      send(
        "rename the tab",
        (d) => d.tabs.rename(RenameRequest(tabId: rename.$1, name: rename.$2)),
      );
    });
  return null;
}, debugLabel: "closingTab");
