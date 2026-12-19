import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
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

final closingTab = Store<String?>.accum((ctx) {
  void send(String what, Future<Object?> Function(Desk desk) run) =>
      unawaited(call(ctx, Call(what, run)));

  ctx
    ..on(tabOpened, (request) async* {
      send("open the tab", (d) => d.tabs.open(request));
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
    })
    ..on(tabSplit, (split) async* {
      send(
        "split the tab",
        (d) => d.tabs.splitInto(
          SplitIntoRequest(
            tabId: split.$1,
            targetTabId: split.$2,
            edge: split.$3,
          ),
        ),
      );
    })
    ..on(tabUnsplit, (tab) async* {
      send(
        "unsplit the tab",
        (d) => d.tabs.unsplit(UnsplitRequest(tabId: tab)),
      );
    })
    ..on(tabHidden, (tab) async* {
      send("hide the tab", (d) => d.tabs.hide(HideRequest(tabId: tab)));
    })
    ..on(tabZoomed, (tab) async* {
      send("zoom the tab", (d) => d.tabs.zoom(ZoomRequest(tabId: tab)));
    })
    ..on(tabRenamed, (rename) async* {
      send(
        "rename the tab",
        (d) => d.tabs.rename(RenameRequest(tabId: rename.$1, name: rename.$2)),
      );
    });
  return null;
}, debugLabel: "closingTab");
