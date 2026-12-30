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

final tabOpened = Event<OpenRequest>();
final tabClosed = Event<String>();
final tabsReordered = Event<(String, IList<String>)>();
final tabFocused = Event<String>();
final tabSplit = Event<(String, String, Edge)>();
final tabUnsplit = Event<String>();
final tabHidden = Event<String>();
final tabZoomed = Event<String>();
final tabRenamed = Event<(String, String)>();

/// Another tab goes on from before a message, or from the end where none is
/// named. (tab, item)
final tabForked = Event<(String, String)>();
final closeLapsed = Event<void>();

/// What tabs do. A move of the window is made by this Mac's deskd, which
/// keeps the window: from another machine's scope it goes there under the
/// tab's remote leaf, and that machine's own window is never moved.
final closingTab = Store<String?>.accum((ctx) {
  void send(String what, Future<Object?> Function(Desk desk) run) =>
      call(ctx, Call(what, run));

  final at = screen(ctx);

  String leafOf(String tab) =>
      at.leaf(deskWorkspace(ctx).projectOfTab(tab)?.id ?? "", tab);

  void onWindow(Event<String> event, String tab, void Function() here) {
    if (at.machine == null) {
      here();
    } else {
      at.fire(event, leafOf(tab));
    }
  }

  /// A tab that [open] opens as it is told goes to [placement] in the window.
  void place(
    String what,
    String project,
    Placement placement,
    Future<String> Function(Desk desk, Placement placement) open,
  ) {
    if (at.machine == null || placement.where is PlacementWhereOffscreen) {
      send(what, (d) => open(d, placement));
      return;
    }
    send(what, (d) async {
      final tab = await open(d, Placement(where: .offscreen(Offscreen())));
      final leaf = at.leaf(project, tab);
      await (switch (placement.where) {
        PlacementWhereBeside(:final beside) => at.fire(tabSplit, (
          leaf,
          leafOf(beside.tabId),
          beside.edge,
        )),
        _ => at.fire(tabFocused, leaf),
      }).settled;
      return tab;
    });
  }

  ctx
    ..on(tabOpened).run(
      (request) => place(
        "open the tab",
        request.projectId,
        request.placement,
        (d, placement) async =>
            (await d.tabs.open(request.deepCopy()..placement = placement))
                .tabId,
      ),
    )
    ..on(tabForked).run((fork) {
      final (tab, item) = fork;
      place(
        "fork the conversation",
        deskWorkspace(ctx).projectOfTab(tab)?.id ?? "",
        shownTabs(ctx).contains(tab)
            ? Placement(
                where: .beside(Beside(tabId: tab, edge: Edge.EDGE_RIGHT)),
              )
            : Placement(where: .alone(Alone())),
        (d, placement) async => (await d.tabs.fork(
          ForkRequest(tabId: tab, itemId: item, placement: placement),
        )).tabId,
      );
    })
    ..on(tabClosed).drop((tab) async* {
      final confirmed = ctx.current == tab;
      try {
        final answer = await desk(ctx).tabs
            .close(CloseRequest(tabId: tab, duringTurnConfirmed: confirmed));
        if (answer.needsConfirmation && !confirmed) {
          yield (_) => tab;
          closeLapsed(ctx);
        } else {
          yield (_) => null;
          if (at.machine != null) {
            at.fire(tabUnsplit, leafOf(tab));
          }
        }
      } on Object catch (error) {
        yield (_) => null;
        faulted(ctx, Fault(what: "close the tab", failure: Failure.of(error)));
      }
    })
    ..on(closeLapsed).restart((_) async* {
      await Future<void>.delayed(const Duration(seconds: 3));
      yield (_) => null;
    })
    ..on(tabsReordered).run(
      (order) => send(
        "reorder the tabs",
        (d) => d.tabs.reorder(
          ReorderRequest(projectId: order.$1, tabIds: order.$2),
        ),
      ),
    )
    ..on(tabFocused).run(
      (tab) => onWindow(
        tabFocused,
        tab,
        () => send(
          "focus the tab",
          (d) => d.tabs.focus(FocusRequest(tabId: tab)),
        ),
      ),
    )
    ..on(tabSplit).run((split) {
      final (tab, target, edge) = split;
      if (at.machine != null) {
        at.fire(tabSplit, (leafOf(tab), leafOf(target), edge));
        return;
      }
      send(
        "split the tab",
        (d) => d.tabs.splitInto(
          SplitIntoRequest(tabId: tab, targetTabId: target, edge: edge),
        ),
      );
    })
    ..on(tabUnsplit).run(
      (tab) => onWindow(
        tabUnsplit,
        tab,
        () => send(
          "unsplit the tab",
          (d) => d.tabs.unsplit(UnsplitRequest(tabId: tab)),
        ),
      ),
    )
    ..on(tabHidden).run(
      (tab) => onWindow(
        tabHidden,
        tab,
        () => send("hide the tab", (d) => d.tabs.hide(HideRequest(tabId: tab))),
      ),
    )
    ..on(tabZoomed).run(
      (tab) => onWindow(
        tabZoomed,
        tab,
        () => send("zoom the tab", (d) => d.tabs.zoom(ZoomRequest(tabId: tab))),
      ),
    )
    ..on(tabRenamed).run(
      (rename) => send(
        "rename the tab",
        (d) => d.tabs.rename(RenameRequest(tabId: rename.$1, name: rename.$2)),
      ),
    );
  return null;
});
