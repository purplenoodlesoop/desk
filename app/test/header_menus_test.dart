import "package:caffeine/caffeine.dart";
import "package:desk/app/theme.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/mcp_menu.dart";
import "package:desk/claude/widget/settings_menu.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/gestures.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

final _models = IList([
  Model(value: "opus", displayName: "Opus 5.5", efforts: ["low", "high"]),
  Model(value: "sonnet", displayName: "Sonnet 5.5", efforts: ["medium"]),
]);

Future<void> _pump(
  WidgetTester tester,
  Widget child,
  List<Object> ran, {
  List<String>? asked,
}) async {
  tester.view
    ..physicalSize = const Size(900, 600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Caffeine(
      scopeFactory: (_) => Scope(
        overrides: {
          claudeActions.overrideWith(
            Store.accum((ctx) {
              ctx
                ..on(modelSet).run((request) => ran.add(request.model))
                ..on(effortSet).run((request) => ran.add(request.effort))
                ..on(modeSet).run((request) => ran.add(request.mode))
                ..on(modelsWanted).run((tab) => asked?.add(tab))
                ..on(mcpReconnected)
                    .run((request) => ran.add(("reconnect", request.name)));
              return true;
            }),
          ),
        },
      ),
      child: MaterialApp(
        theme: Brightness.dark.desk,
        home: Material(
          child: _Live(
            child: Align(alignment: Alignment.topLeft, child: child),
          ),
        ),
      ),
    ),
  );
}

class _Live extends StatelessWidget {
  const _Live({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    context.state(claudeActions, listen: false);
    return child;
  }
}

void main() {
  testWidgets(
    "the model popup shows the running model's efforts beside the models and "
    "the mode apart, and stays open while choosing",
    (tester) async {
      final ran = <Object>[];
      await _pump(
        tester,
        SettingsMenu(
          tab: Tab(id: "t"),
          state: ClaudeTabState(
            model: "claude-opus-5-5",
            effort: "high",
            permissionMode: "auto",
          ),
          models: _models,
          compact: false,
        ),
        ran,
      );
      await tester.tap(find.text("Opus 5.5 · high · auto"));
      await tester.pumpAndSettle();
      for (final title in ["Model", "Effort", "Mode"]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text("low"), findsOneWidget);
      expect(find.text("medium"), findsNothing);

      await tester.tap(find.text("low"));
      await tester.tap(find.text("plan"));
      await tester.tap(find.text("Sonnet 5.5"));
      await tester.pumpAndSettle();
      expect(ran, ["low", "plan", "sonnet"]);
      expect(find.text("Model"), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text("Model"), findsNothing);
    },
  );

  testWidgets("an agent's tab is put on ask or auto, a program's on nothing", (
    tester,
  ) async {
    final ran = <Object>[];
    for (final (mode, choice) in [
      ("default", true),
      ("bypassPermissions", false),
    ]) {
      await _pump(
        tester,
        SettingsMenu(
          key: ValueKey(mode),
          tab: Tab(id: "t", kind: TabKind.TAB_KIND_AGENT, agentId: "kiro"),
          state: ClaudeTabState(
            model: "opus",
            effort: "high",
            permissionMode: mode,
          ),
          models: _models,
          compact: false,
        ),
        ran,
      );
      await tester.tap(find.textContaining("Opus 5.5 · high"));
      await tester.pumpAndSettle();
      expect(find.text("plan"), findsNothing);
      expect(find.text("Mode"), choice ? findsOneWidget : findsNothing);
      if (choice) {
        await tester.tap(find.text("auto"));
        await tester.pumpAndSettle();
      }
    }
    expect(ran, ["auto"]);
  });

  testWidgets("a model is not shown by its id while its name is on the way", (
    tester,
  ) async {
    await _pump(
      tester,
      SettingsMenu(
        tab: Tab(id: "t"),
        state: ClaudeTabState(model: "claude-opus-5-5"),
        models: null,
        compact: false,
      ),
      [],
    );
    expect(find.text("Claude"), findsOneWidget);
    expect(find.textContaining("claude-opus"), findsNothing);
  });

  testWidgets(
    "each opening of the model popup asks again what the tab offers",
    (tester) async {
      final asked = <String>[];
      await _pump(
        tester,
        SettingsMenu(
          tab: Tab(id: "t"),
          state: ClaudeTabState(model: "claude-opus-5-5", effort: "high"),
          models: _models,
          compact: false,
        ),
        [],
        asked: asked,
      );
      for (final times in [1, 1, 2]) {
        await tester.tap(find.text("Opus 5.5 · high"));
        await tester.pumpAndSettle();
        expect(asked.length, times);
      }
    },
  );

  testWidgets(
    "a model Claude Code does not list yet is chosen by typing its id",
    (tester) async {
      final ran = <Object>[];
      await _pump(
        tester,
        SettingsMenu(
          tab: Tab(id: "t"),
          state: ClaudeTabState(model: "claude-opus-5-5", effort: "high"),
          models: _models,
          compact: false,
        ),
        ran,
      );
      await tester.tap(find.text("Opus 5.5 · high"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Other model…"));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), "claude-opus-5-6");
      await tester.tap(find.text("Use"));
      await tester.pumpAndSettle();
      expect(ran, ["claude-opus-5-6"]);
    },
  );

  testWidgets(
    "MCP servers show their short name and status, and their actions on hover",
    (tester) async {
      final ran = <Object>[];
      await _pump(
        tester,
        McpMenu(
          project: Project(id: "p"),
          tab: "t",
          state: ClaudeTabState(
            mcpServers: [
              McpServer(
                name: "plugin:github:github",
                status: McpStatus.MCP_STATUS_FAILED,
              ),
              McpServer(
                name: "claude.ai Gmail",
                status: McpStatus.MCP_STATUS_NEEDS_SIGN_IN,
              ),
              McpServer(name: "linear", status: McpStatus.MCP_STATUS_CONNECTED),
            ],
          ),
        ),
        ran,
      );
      await tester.tap(find.text("MCP 1"));
      await tester.pumpAndSettle();
      expect(find.text("github"), findsOneWidget);
      expect(find.text("Gmail"), findsOneWidget);
      expect(find.text("claude.ai"), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
      expect(find.text("Reconnect").hitTestable(), findsNothing);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text("github")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Reconnect").hitTestable());
      await tester.pumpAndSettle();
      expect(ran, [("reconnect", "plugin:github:github")]);
    },
  );
}
