import "package:caffeine/caffeine.dart";
import "package:desk/claude/widget/passage.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/tabs.pbgrpc.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";
import "package:material_ui/material_ui.dart" hide Tab;

final class _Tabs extends TabsServiceBase {
  final forks = <ForkRequest>[];

  @override
  Future<ForkResponse> fork(ServiceCall call, ForkRequest request) async {
    forks.add(request);
    return ForkResponse(tabId: "fork");
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Three tabs, of which the window shows "shown" alone.
final _workspace = WorkspaceSnapshot(
  projects: [
    Project(
      id: "p",
      tabs: [
        Tab(id: "shown", name: "queue", kind: TabKind.TAB_KIND_CLAUDE),
        Tab(id: "away", kind: TabKind.TAB_KIND_AGENT),
        Tab(id: "zsh", kind: TabKind.TAB_KIND_SHELL),
      ],
    ),
  ],
  window: WindowLayout(
    focusedTab: "shown",
    root: layout.Split(node: const .leaf("shown")),
  ),
);

void main() {
  Future<(Scope, _Tabs, List<Object>)> machine({bool remote = false}) async {
    final tabs = _Tabs();
    final server = Server.create(services: [tabs]);
    await server.serve(address: "127.0.0.1", port: 0);
    addTearDown(() => server.shutdown().ignore());
    final window = <Object>[];
    final scope = Scope(
      overrides: {
        desk.overrideWith(Desk.at("127.0.0.1", server.port ?? 0)),
        link.overrideWith(Store.accum((_) => const Link.up())),
        deskWorkspace.overrideWith(Store.accum((_) => _workspace)),
        workspace.overrideWith(Store.accum((_) => _workspace)),
        if (remote)
          screen.overrideWith(
            Store.accum(
              (_) => Screen.remote(
                machine: "forge",
                toWindow: <T>(event, value) {
                  window.add(value as Object);
                  return Firing(Future<void>.value());
                },
              ),
            ),
          ),
      },
    );
    addTearDown(scope.dispose);
    scope
      ..read(fault)
      ..read(underway)
      ..read(commands)
      ..read(closingTab);
    return (scope, tabs, window);
  }

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 300 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue);
  }

  test("a fork opens to the right of its source, or by itself when that is not "
      "on screen; a shell has none", () async {
    final (scope, tabs, _) = await machine();
    scope
      ..fire(aimed, (Command.fork, const Aim.tab("zsh")))
      ..fire(aimed, (Command.fork, const Aim.tab("shown")));
    await until(() => tabs.forks.length == 1);
    scope.fire(tabForked, ("away", "m"));
    await until(() => tabs.forks.length == 2);
    await until(() => scope.read(underway) == 0);
    expect(tabs.forks, [
      ForkRequest(
        tabId: "shown",
        itemId: "",
        placement: Placement(
          where: .beside(Beside(tabId: "shown", edge: layout.Edge.EDGE_RIGHT)),
        ),
      ),
      ForkRequest(
        tabId: "away",
        itemId: "m",
        placement: Placement(where: .alone(Alone())),
      ),
    ]);
  });

  test("another machine's fork takes its place in this Mac's window", () async {
    final (scope, tabs, window) = await machine(remote: true);
    scope.fire(tabForked, ("shown", ""));
    await until(() => window.isNotEmpty && scope.read(underway) == 0);
    expect(tabs.forks.single.placement.where, isA<PlacementWhereOffscreen>());
    expect(window, [
      ("@forge/p/fork", "@forge/p/shown", layout.Edge.EDGE_RIGHT),
    ]);
  });

  testWidgets("where a conversation was forked leads to its source for as long "
      "as that is open", (tester) async {
    final went = <String>[];
    Future<void> tapSource(String tab) async {
      await tester.pumpWidget(
        Caffeine(
          scopeFactory: (_) =>
              Scope(
                overrides: {
                  workspace.overrideWith(Store.accum((_) => _workspace)),
                },
              )..read(
                Store<bool>.accum((ctx) {
                  ctx.on(tabRevealed).run(went.add);
                  return true;
                }),
              ),
          child: MaterialApp(
            home: Material(
              child: ForkOriginLine(
                item: Item(),
                origin: ForkOrigin(tabId: tab, tabName: "queue", folder: "/q"),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text("queue"));
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tapSource("closed");
    expect(went, isEmpty);
    await tapSource("shown");
    expect(went, ["shown"]);
  });
}
