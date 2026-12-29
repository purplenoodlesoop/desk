import "dart:async";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/device_key.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/phone/store/alerts.dart";
import "package:desk/phone/store/machine_list.dart";
import "package:desk/status/model/told_news.dart";
import "package:desk/status/store/claude_news.dart";
import "package:desk/status/store/status.dart";
import "package:desk/watch/model/waiting_shelf.dart";
import "package:desk/watch/model/watch_host.dart";
import "package:desk/watch/store/watching.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";

final _next = Event<WorkspaceSnapshot>(debugLabel: "next snapshot");

WorkspaceSnapshot _waiting(Set<String> ids) => WorkspaceSnapshot(
  projects: [
    Project(
      id: "p",
      name: "notes",
      tabs: [
        for (final id in ids)
          Tab(id: id, name: id, attention: Attention.ATTENTION_NEEDS_YOU),
      ],
    ),
  ],
);

class _Shelf implements MachineShelf {
  _Shelf(this.saved);

  IMap<String, String>? saved;

  @override
  Future<IMap<String, String>?> read() async => saved;

  @override
  Future<void> write(IMap<String, String> machines) async => saved = machines;
}

class _Host extends WatchHost {
  final said = <String>[];

  @override
  Future<void> watch() async => said.add("watch");

  @override
  Future<void> hold({required bool isHeld}) async =>
      said.add(isHeld ? "held" : "free");
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("what starts to wait while an update goes in is told by the service "
      "after it, and nothing twice", () async {
    final folder = Directory.systemTemp.createTempSync("waiting");
    addTearDown(() => folder.deleteSync(recursive: true));
    final told = <String>[];
    Future<Scope> start({required bool opened}) async {
      final shelf = WaitingShelf(() async => folder);
      if (!opened) {
        await shelf.read();
      }
      return Scope(
        overrides: {
          remoteMachine.overrideWith(Store.accum((_) => "forge")),
          waitingShelf.overrideWith(Store.accum((_) => shelf)),
          alertShown.overrideWith(
            Store.accum(
              (_) =>
                  (alert) async => told.add(alert.tab),
            ),
          ),
          deskWorkspace.overrideWith(
            Store.accum((ctx) {
              ctx.on(_next).set((next) => next);
              return WorkspaceSnapshot();
            }),
          ),
        },
      )..read(needingAlerts);
    }

    Future<void> kept(Set<String> tabs) async {
      final watch = Stopwatch()..start();
      while (watch.elapsed < const Duration(seconds: 20)) {
        final shelf = WaitingShelf(() async => folder);
        await shelf.read();
        if (shelf.of("forge") == tabs.lock) {
          return;
        }
      }
      fail("$tabs are not kept");
    }

    final first = await start(opened: true);
    await first.fire(_next, _waiting({"1"})).settled;
    await pumpEventQueue();
    await first.fire(_next, _waiting({"1", "2"})).settled;
    await pumpEventQueue();
    expect(told, ["2"]);
    await kept({"1", "2"});
    first.dispose();

    final updated = await start(opened: false);
    await updated.fire(_next, _waiting({"1", "2", "3"})).settled;
    await pumpEventQueue();
    expect(told, ["2", "3"]);
    await kept({"1", "2", "3"});
    updated.dispose();

    final opened = await start(opened: true);
    await opened.fire(_next, _waiting({"1", "2", "3", "4"})).settled;
    await pumpEventQueue();
    expect(told, ["2", "3"], reason: "whoever opens desk sees what waits");
    opened.dispose();
  });

  test("the machines follow the list: none before it is read, and one whose "
      "address stays is left connected", () async {
    final opened = <String>[];
    final shelf = _Shelf(IMap(const {"a": "192.0.2.1:1", "b": "192.0.2.2:1"}));
    final app = Scope(
      overrides: {
        localMachine.overrideWith(Store.accum((_) => false)),
        machineShelf.overrideWith(Store.accum((_) => shelf)),
        machineAddresses.overrideWith(phoneMachines()),
        machineOpener.overrideWith(
          Store.accum(
            (_) => (name, address) {
              opened.add("$name at ${address.host}");
              return Scope();
            },
          ),
        ),
      },
    );
    addTearDown(app.dispose);
    expect(app.read(machines), isEmpty);
    await pumpEventQueue();
    final before = app.read(machines);
    expect(before.map((each) => each.name), ["a", "b"]);
    await app
        .fire(
          machinesSaved,
          IMap(const {"a": "192.0.2.1:1", "b": "192.0.2.3:1"}),
        )
        .settled;
    await pumpEventQueue();
    expect(app.read(machines).first, before.first);
    expect(opened, ["a at 192.0.2.1", "b at 192.0.2.2", "b at 192.0.2.3"]);
  });

  test("on a phone the window tells no news of Claude Code and leaves it to "
      "the service", () async {
    final folder = Directory.systemTemp.createTempSync("told");
    addTearDown(() => folder.deleteSync(recursive: true));
    final news = ToldNews(() async => folder);
    final app = Scope(
      overrides: {
        localMachine.overrideWith(Store.accum((_) => false)),
        machineAddresses.overrideWith(
          Store.accum((_) => IMap(const {"forge": "127.0.0.1:9"})),
        ),
      },
    );
    addTearDown(app.dispose);
    final window = app.read(machines).whereType<Remote>().single.scope;
    expect(window.read(newsBell), isNull);
    final quiet = Scope(
      overrides: {
        newsBell.overrideWith(Store.accum((_) => null)),
        toldNews.overrideWith(Store.accum((_) => news)),
        status.overrideWith(
          Store.accum(
            (_) => StatusSnapshot(
              claudeCheck: ClaudeCheck(news: [ClaudeNews(id: "a")]),
            ),
          ),
        ),
      },
    )..read(claudeNews);
    addTearDown(quiet.dispose);
    await pumpEventQueue();
    expect(quiet.read(claudeNews), {"a"}.lock);
    expect(await news.claim("a"), isTrue, reason: "still for the service");
  });

  test("a message that is written, and then on its way, holds an update back "
      "until it is there", () async {
    final field = TextEditingController();
    final composer = Composer(field: field, focus: FocusNode());
    addTearDown(composer.dispose);
    final forge = Scope(
      overrides: {
        composers.overrideWith(Store.accum((_) => {"tab": composer}.lock)),
      },
    )..read(fault);
    addTearDown(forge.dispose);
    final host = _Host();
    final app = Scope(
      overrides: {
        localMachine.overrideWith(Store.accum((_) => false)),
        deviceKey.overrideWith(Store.accum((_) => Future.value())),
        machines.overrideWith(
          Store.accum(
            (_) => IListConst([Machine.remote(name: "forge", scope: forge)]),
          ),
        ),
        watchHost.overrideWith(Store.accum((_) => host)),
      },
    )..read(watching);
    addTearDown(app.dispose);
    await pumpEventQueue();
    expect(host.said, ["free", "watch"]);
    field.text = "and";
    await pumpEventQueue();
    expect(host.said.last, "held");
    final there = Completer<void>();
    forge.fire(call, Call("send the message", (_) => there.future));
    field.clear();
    await pumpEventQueue();
    expect(host.said.last, "held");
    there.complete();
    await pumpEventQueue();
    expect(host.said.last, "free");
    expect(host.said.where((word) => word == "free"), hasLength(2));
  });
}
