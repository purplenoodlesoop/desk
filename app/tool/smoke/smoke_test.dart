import "dart:io";
import "dart:ui" as ui;

import "package:caffeine/caffeine.dart";
import "package:desk/app/app.dart";
import "package:desk/attention/store/notifier.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

final class Smoke {
  Smoke(this.tester);

  final WidgetTester tester;
  final GlobalKey key = GlobalKey();

  static final String out =
      Platform.environment["DESK_SHOTS"] ?? Directory.systemTemp.path;
  static final String home = Platform.environment["DESK_HOME"] ?? "";

  Future<Scope> open() async {
    final scope = Scope(
      overrides: {notifier.overrideWith(Store.accum((_) => 0))},
    );
    await tester.binding.setSurfaceSize(const Size(1632, 892));
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Caffeine(scopeFactory: (_) => scope, child: const DeskApp()),
      ),
    );
    return scope;
  }

  Future<void> fonts() async {
    for (final (family, files) in [
      (
        "Inter",
        ["Inter-Regular.ttf", "Inter-Medium.ttf", "Inter-SemiBold.ttf"],
      ),
      (
        "FiraCode Nerd Font Mono",
        ["FiraCodeNerdFontMono-Regular.ttf", "FiraCodeNerdFontMono-Medium.ttf"],
      ),
      ("Noto Sans Symbols 2", ["NotoSansSymbols2-Regular.otf"]),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        final bytes = File("assets/fonts/$file").readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  }

  Future<void> until(bool Function() done, {int seconds = 20}) async {
    for (var i = 0; i < seconds * 10 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await tester.pump();
  }

  Future<void> shot(String name) async {
    await tester.pump();
    final boundary = key.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      return;
    }
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png != null) {
        File("$out/$name.png").writeAsBytesSync(png.buffer.asUint8List());
      }
    });
  }
}

void main() {
  LiveTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets("against a running deskd", (tester) async {
    final smoke = Smoke(tester);
    await tester.runAsync(smoke.fonts);
    final scope = await smoke.open();
    await smoke.until(() => scope.read(link) is Up);
    expect(scope.read(link), isA<Up>());

    await projectAdded(scope, "${Smoke.home}/proj-a").settled;
    await smoke.until(() => scope.read(workspace).projects.isNotEmpty);
    final project = scope.read(workspace).projects.first;
    await projectShown(scope, project.id).settled;
    await smoke.until(
      () => scope.read(workspace).shownProjects.contains(project.id),
    );
    await smoke.shot("smoke-1-project");

    await commanded(scope, Command.newShell).settled;
    await smoke.until(
      () =>
          scope.read(workspace).focusedTab.isNotEmpty &&
          scope.read(shells).isNotEmpty,
    );
    final shellTab = scope.read(workspace).focusedTab;
    await smoke.until(() => false, seconds: 2);
    scope.read(shells)[shellTab]?.controller.sendText("echo hello from desk\r");
    await smoke.until(() => false, seconds: 2);
    await smoke.shot("smoke-2-shell");

    await commanded(scope, Command.newClaude).settled;
    await smoke.until(
      () =>
          scope.read(workspace).focusedTab != shellTab &&
          scope.read(composers).isNotEmpty,
    );
    final claudeTab = scope.read(workspace).focusedTab;
    scope.read(composers)[claudeTab]?.field.text =
        "Write the numbers one to forty in words, one per line, "
        "then a last line with exactly: pong";
    await submitted(scope, (claudeTab, false)).settled;
    await smoke.until(
      () => scope.read(transcripts)[claudeTab]?.known?.hasLiveness() ?? false,
      seconds: 60,
    );
    await smoke.until(() => false, seconds: 1);
    await smoke.shot("smoke-3a-live");
    await smoke.until(() {
      final transcript = scope.read(transcripts)[claudeTab];
      return transcript is Loaded &&
          transcript.items.any(
            (item) => (item.content as ItemContentAssistantText).assistantText
                .toLowerCase()
                .contains("pong"),
          ) &&
          transcript.state.turn == TurnState.TURN_STATE_IDLE;
    }, seconds: 90);
    await smoke.shot("smoke-3-claude");

    await tabSplit(scope, (shellTab, claudeTab, Edge.EDGE_RIGHT)).settled;
    await smoke.until(() => scope.read(workspace).shownTabs.length == 2);
    await smoke.until(() => false, seconds: 2);
    await smoke.shot("smoke-4-split");

    await tester.pumpWidget(const SizedBox.shrink());
    scope.dispose();
    await smoke.until(() => false, seconds: 1);
    final again = await smoke.open();
    await smoke.until(
      () =>
          again.read(link) is Up &&
          again.read(workspace).shownTabs.length == 2 &&
          again.read(transcripts)[claudeTab] is Loaded,
    );
    await smoke.until(() => false, seconds: 3);
    await smoke.shot("smoke-5-reopened");
    expect(again.read(workspace).shownTabs.length, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    again.dispose();
  });
}
