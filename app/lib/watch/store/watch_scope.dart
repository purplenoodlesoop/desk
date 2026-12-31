import "package:caffeine/caffeine.dart";
import "package:desk/link/model/device_key.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/device_key.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/phone/phone_scope.dart";
import "package:desk/phone/store/alerts.dart";
import "package:desk/status/model/news_bell.dart";
import "package:desk/status/store/claude_news.dart";
import "package:desk/status/store/status.dart";
import "package:desk/update/store/updating.dart";
import "package:desk/watch/model/waiting_shelf.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:molt/molt.dart";

/// What the window says of itself to `WatchHost.hold`.
final windowHolds = Event<bool>();

/// What the service's scope says differently from the window's: of each machine
/// it holds no more than what it notifies of, and it is the one that does.
Set<StoreOverride> watchOverrides({
  required WaitingShelf shelf,
  required bool isHeld,
}) => {
  ...phoneOverrides,
  waitingShelf.overrideWith(Store.accum((_) => shelf)),
  machineOpener.overrideWith(
    Store.accum(
      (ctx) =>
          (name, address) =>
              Scope(
                  overrides: {
                    deviceKey.overrideWith(
                      Store<Future<DeviceKey?>>.accum((_) => deviceKey(ctx)),
                    ),
                    desk.overrideWith(Desk.at(address.host, address.port)),
                    remoteMachine.overrideWith(Store.accum((_) => name)),
                    waitingShelf.overrideWith(Store.accum((_) => shelf)),
                    newsBell.overrideWith(Store.accum((_) => const NewsBell())),
                  },
                )
                ..read(deskWorkspace)
                ..read(needingAlerts)
                ..read(status)
                ..read(claudeNews)
                ..read(link),
    ),
  ),
  if (updatesItself) ...{
    updateSource,
    updateSisters.overrideWith(Store.accum((_) => true)),
    keepingNotices,
    updateFree.overrideWith(
      Store.accum((ctx) {
        ctx.on(windowHolds).set((holds) => !holds);
        return !isHeld;
      }),
    ),
    update,
  },
};
