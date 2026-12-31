import "dart:convert";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/app/app.dart";
import "package:desk/attention/store/notifier.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/claude/store/endings.dart";
import "package:desk/claude/store/runs.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/shell.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/image/store/image_reader.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/palette/store/palette.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// The app's own code against the deskd that `nix run .#app-smoke` puts into
/// a temporary folder. Claude Code is the stand-in of the stories, which plays
/// `deskd/Stories/claude.turns`.
final class Smoke {
  Smoke(this.tester)
    : scope = Scope(overrides: {notifier.overrideWith(Store.accum((_) => 0))});

  final WidgetTester tester;
  final Scope scope;

  static final String home = Platform.environment["DESK_HOME"] ?? "";
  static final String folder = File(home).parent.path;

  Future<void> open() async {
    await tester.binding.setSurfaceSize(const Size(1632, 892));
    await tester.pumpWidget(
      Caffeine(scopeFactory: (_) => scope, child: const DeskApp()),
    );
    await until("the link", () => scope.read(link) is Up);
  }

  Future<void> rest(int milliseconds) async {
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: milliseconds)),
    );
    await tester.pump();
  }

  Future<void> until(String what, bool Function() done) async {
    final clock = Stopwatch()..start();
    while (!done()) {
      if (clock.elapsed > const Duration(seconds: 40)) {
        fail("waited in vain for $what");
      }
      await rest(40);
    }
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  Future<T?> io<T>(Future<T> Function() run) => tester.runAsync(run);

  /// Lets a turn go on that waits for this word, or deskd start again.
  Future<void> lets(String word) => io(() => File("$folder/go-$word").create());

  WorkspaceSnapshot get space => scope.read(workspace);
  Project get project => space.projects.single;

  ClaudeTabState? state(String tab) => scope.read(transcripts)[tab]?.known;

  bool idle(String tab) => state(tab)?.turn == TurnState.TURN_STATE_IDLE;

  IList<Item> items(String tab) => switch (scope.read(transcripts)[tab]) {
    Loaded(:final items) => items,
    _ => const IListConst([]),
  };

  bool said(String tab, String text) => items(tab).any(
    (item) => switch (item.content) {
      ItemContentAssistantText(:final assistantText) => assistantText.contains(
        text,
      ),
      _ => false,
    },
  );

  Iterable<PermissionRequest> permissions(String tab) =>
      items(tab)
          .map((item) => item.content)
          .whereType<ItemContentPermission>()
          .map((content) => content.permission);

  QuestionRequest? question(String tab) =>
      items(tab)
          .map((item) => item.content)
          .whereType<ItemContentQuestion>()
          .map((content) => content.question)
          .firstOrNull;

  Item? asked(String tab, String text) =>
      items(tab)
          .where((item) => item.content == ItemContentUserText(text))
          .firstOrNull;

  Future<void> send(String tab, String text) async {
    scope.read(composers)[tab]?.field.text = text;
    await submitted(scope, (tab, false)).settled;
  }

  Future<void> asks(String tab, String text, String answer) async {
    await send(tab, text);
    await until("the answer to $text", () => said(tab, answer) && idle(tab));
  }

  Future<String> opens(OpenRequest request) async {
    final before = project.tabs.map((tab) => tab.id).toISet();
    await tabOpened(scope, request..projectId = project.id).settled;
    String? opened() => project.tabs
        .map((tab) => tab.id)
        .where((id) => !before.contains(id))
        .firstOrNull;
    await until("the tab", () => opened() != null);
    return opened() ?? "";
  }

  Future<String> claude() async {
    final tab = await opens(
      OpenRequest(
        what: .newClaude(NewClaude()),
        placement: Placement(where: .alone(Alone())),
      ),
    );
    await until(
      "its conversation",
      () =>
          scope.read(transcripts)[tab] is Loaded &&
          scope.read(composers).containsKey(tab),
    );
    return tab;
  }

  Future<String> shown(String shell) async {
    final read = await io(
      () => scope.read(desk).shell.read(ReadRequest(tabId: shell)),
    );
    return utf8.decode(read?.data ?? const [], allowMalformed: true);
  }

  /// Types into the shell until this is shown.
  Future<void> types(String shell, String text, String wanted) async {
    if (scope.read(shells)[shell] case final Feed feed) {
      feed.controller.sendText("$text\r");
    }
    for (var tries = 0; tries < 100; tries++) {
      if ((await shown(shell)).contains(wanted)) {
        return;
      }
      await rest(100);
    }
    fail("the shell does not show $wanted: ${await shown(shell)}");
  }
}

void main() {
  LiveTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets("a day of somebody who uses desk", (tester) async {
    expect(
      Smoke.home,
      startsWith("/tmp/app-smoke."),
      reason: "never the owner's own: nix run .#app-smoke",
    );
    final smoke = Smoke(tester);
    final scope = smoke.scope;
    await smoke.open();
    await projectAdded(scope, "${Smoke.folder}/work").settled;
    await smoke.until("the project", () => smoke.space.projects.isNotEmpty);
    await smoke.until(
      "the limits",
      () => scope.read(status).usage.windows.length == 2,
    );

    // A message, and one that waits behind it.
    final one = await smoke.claude();
    await smoke.asks(one, "hello", "Good morning");
    await smoke.send(one, "take a moment");
    await smoke.until("the first words", () => smoke.said(one, "Wait."));
    await smoke.send(one, "say more please");
    await smoke.until("the queue", () => smoke.state(one)!.queue.length == 1);
    await queuedEdited(
      scope,
      EditQueuedRequest(
        tabId: one,
        queuedId: smoke.state(one)!.queue.single.id,
        text: "look around",
      ),
    ).settled;
    await smoke.until(
      "the change",
      () => smoke.state(one)!.queue.single.text == "look around",
    );
    await smoke.lets("moment");
    await smoke.until(
      "both answers",
      () =>
          smoke.said(one, "There it is.") &&
          smoke.said(one, "Done looking.") &&
          smoke.idle(one),
    );
    await smoke.send(one, "take long");
    await smoke.until("the turn", () => smoke.said(one, "This takes a while."));
    await interrupted(scope, one).settled;
    await smoke.until(
      "its end",
      () =>
          smoke.idle(one) &&
          smoke
              .items(one)
              .any((item) => item.content is ItemContentInterrupted),
    );

    // What it asks.
    PermissionRequest? asked() => smoke
        .permissions(one)
        .where((permission) => !permission.answered)
        .firstOrNull;
    for (final isAllowed in [true, false]) {
      await smoke.send(one, "make a file");
      await smoke.until("the question", () => asked() != null);
      await answered(
        scope,
        AnswerRequest(
          tabId: one,
          requestId: asked()?.requestId,
          answer: isAllowed ? .allow(Allow()) : .deny(Deny(message: "no")),
        ),
      ).settled;
      await smoke.until("the end", () => asked() == null && smoke.idle(one));
    }
    expect(smoke.permissions(one).map((permission) => permission.allowed), [
      true,
      false,
    ]);
    QuestionRequest? question() => smoke.question(one);
    await smoke.send(one, "ask me");
    await smoke.until("the choice", () => question() != null);
    await answered(
      scope,
      AnswerRequest(
        tabId: one,
        requestId: question()?.requestId,
        answer: .answers(Answers(answers: {"Which colour?": "Blue"}.entries)),
      ),
    ).settled;
    await smoke.until(
      "the answer",
      () => smoke.said(one, "Blue it is.") && smoke.idle(one),
    );
    expect(question()?.answers["Which colour?"], "Blue");

    // A picture, a command behind the turn, and other choices.
    const picture =
        "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAFUlEQVR42mNk+M9Qz0AE"
        "YBxVSF+FAAhKDveksOjmAAAAAElFTkSuQmCC";
    final file = File("${Smoke.folder}/red.png");
    await smoke.io(() => file.writeAsBytes(base64Decode(picture)));
    await smoke.io(() => dropped(scope, (one, [file.path].lock)).settled);
    await smoke.until(
      "the draft",
      () => scope.read(composers)[one]?.images.length == 1,
    );
    await smoke.send(one, "see this");
    String? key() =>
        smoke.items(one).expand((item) => item.userImageKeys).firstOrNull;
    await smoke.until("the picture", () => key() != null && smoke.idle(one));
    final read = await smoke.io(() => scope.read(imageReader)(key() ?? ""));
    expect(read, base64Decode(picture));
    await smoke.send(one, "run behind");
    Run? behind() =>
        smoke.state(one)!.runs.where((run) => run.background).firstOrNull;
    await smoke.until("the command", () => behind() != null && smoke.idle(one));
    scope.read(runOutputs);
    final output = ReadRunOutputRequest(tabId: one, runId: behind()?.id);
    bool printed(String text) =>
        scope.read(runOutputs).values.any((all) => all.contains(text));
    await runOutputOpened(scope, output).settled;
    await smoke.until("its output", () => printed("serving"));
    await smoke.io(
      () =>
          File("${Smoke.folder}/output.txt")
              .writeAsString("and more\n", mode: FileMode.append),
    );
    await smoke.until("what it prints later", () => printed("and more"));
    await runOutputClosed(scope, output).settled;
    await modelSet(scope, SetModelRequest(tabId: one, model: "opus")).settled;
    await effortSet(scope, SetEffortRequest(tabId: one, effort: "low")).settled;
    await modeSet(
      scope,
      SetPermissionModeRequest(tabId: one, mode: "plan"),
    ).settled;
    await smoke.until("the choices", () {
      final state = smoke.state(one)!;
      return state.model.contains("opus") &&
          state.effort == "low" &&
          state.permissionMode == "plan";
    });

    // Back, and found again.
    await rewound(scope, (one, smoke.asked(one, "ask me")?.id ?? "")).settled;
    await smoke.until(
      "the shorter conversation",
      () =>
          scope.read(transcripts)[one] is Loaded &&
          smoke.asked(one, "ask me") == null,
    );
    await smoke.asks(one, "and on", "Yes.");
    await paletteToggled(scope, true).settled;
    scope
      ..read(paletteHits)
      ..read(paletteQuery).text = "looking";
    await paletteTyped(scope, "looking").settled;
    await smoke.until("a hit", () => scope.read(paletteHits).$2.isNotEmpty);
    await paletteToggled(scope, false).settled;

    // A shell beside it, and a second tab.
    final shell = await smoke.opens(
      OpenRequest(
        what: .newShell(NewShell()),
        placement: Placement(
          where: .beside(Beside(tabId: one, edge: Edge.EDGE_RIGHT)),
        ),
      ),
    );
    await smoke.until("the terminal", () => scope.read(shells)[shell] is Live);
    await smoke.types(shell, r"kept=still; echo söme-$((40+2))", "söme-42");
    expect(smoke.space.shownTabs.length, 2);
    final two = await smoke.claude();
    await tabRenamed(scope, (two, "second")).settled;
    await smoke.until("the name", () => smoke.space.tab(two)?.name == "second");
    await smoke.send(two, "take long");
    await smoke.until("its turn", () => smoke.said(two, "This takes a while."));
    await tabClosed(scope, two).settled;
    await smoke.until("the question", () => scope.read(closingTab) == two);
    await tabClosed(scope, two).settled;
    await smoke.until("it to be gone", () => smoke.space.tab(two) == null);
    await sessionsWanted(scope, smoke.project.id).settled;
    await smoke.until(
      "the sessions of before",
      () => scope.read(sessions)[smoke.project.id]?.isNotEmpty ?? false,
    );

    // Another agent goes on with a conversation, and Claude after it.
    final three = await smoke.claude();
    scope.read(endings);
    await smoke.asks(three, "hello", "Good morning");
    await smoke.send(three, "run behind");
    await smoke.until(
      "what it leaves running",
      () => smoke.state(three)!.runs.isNotEmpty && smoke.idle(three),
    );
    final other = SetAgentRequest(tabId: three, agentId: "turn");
    await agentSet(scope, other).settled;
    await smoke.until(
      "the question of what ends",
      () => scope.read(endings)[three] != null,
    );
    expect(smoke.space.tab(three)?.kind, TabKind.TAB_KIND_CLAUDE);
    await agentSet(scope, other.deepCopy()..endingConfirmed = true).settled;
    await smoke.until(
      "the other agent",
      () => smoke.space.tab(three)?.agentId == "turn",
    );
    await smoke.asks(three, "look", "There is one file.");
    await smoke.until(
      "its models",
      () =>
          scope
              .read(models)[three]
              ?.any((model) => model.value == "other/model") ??
          false,
    );
    await agentSet(
      scope,
      SetAgentRequest(tabId: three, agentId: "claude"),
    ).settled;
    await smoke.until(
      "Claude again",
      () => smoke.space.tab(three)?.kind == TabKind.TAB_KIND_CLAUDE,
    );
    await smoke.asks(three, "and on", "Yes.");
    expect(
      smoke
          .items(three)
          .map((item) => item.content)
          .whereType<ItemContentAgentChange>()
          .map((content) => content.agentChange.agentId),
      ["turn", "claude"],
    );

    // Back behind the change of agents, and all of it brought back.
    final whole = smoke.items(three).map((item) => item.id).toList();
    await rewound(scope, (
      three,
      smoke.asked(three, "run behind")?.id ?? "",
    )).settled;
    await smoke.until(
      "the way to bring it back",
      () => smoke.state(three)!.canBringBack,
    );
    expect(smoke.items(three).length, lessThan(whole.length));
    await rewound(scope, (three, "")).settled;
    await smoke.until(
      "all of it again",
      () => smoke.items(three).length == whole.length,
    );
    expect(smoke.items(three).map((item) => item.id), whole);
    await smoke.until(
      "nothing more to bring back",
      () => !smoke.state(three)!.canBringBack,
    );

    // While Claude works, the other waits, and what is chosen is for it.
    await smoke.send(three, "take long");
    await smoke.until(
      "the turn",
      () => smoke.said(three, "This takes a while."),
    );
    await agentSet(scope, other).settled;
    NextSettings next() => smoke.state(three)!.nextSettings;
    await smoke.until("what it offers", () => next().models.isNotEmpty);
    expect(smoke.space.tab(three)?.kind, TabKind.TAB_KIND_CLAUDE);
    await modelSet(
      scope,
      SetModelRequest(tabId: three, model: "other/model"),
    ).settled;
    await smoke.until("its model", () => next().model == "other/model");
    await interrupted(scope, three).settled;
    await smoke.until(
      "its turn to come",
      () => smoke.space.tab(three)?.agentId == "turn",
    );

    // A fork has all that was said, and both go on.
    final said = smoke.items(three).map((item) => item.id);
    final before = smoke.project.tabs.map((tab) => tab.id).toISet();
    await tabForked(scope, (three, "")).settled;
    Tab? fork() =>
        smoke.project.tabs.where((tab) => !before.contains(tab.id)).firstOrNull;
    await smoke.until(
      "the fork",
      () => smoke.items(fork()?.id ?? "").length == said.length + 1,
    );
    expect(fork()?.forkedFrom, three);
    expect(
      smoke.items(fork()?.id ?? "").map((item) => item.id).take(said.length),
      said,
    );
    expect(
      smoke.items(fork()?.id ?? "").last.content,
      isA<ItemContentForkOrigin>(),
    );

    // deskd starts again in the middle of a turn.
    await tabFocused(scope, one).settled;
    await smoke.send(one, "take longer");
    await smoke.until("the first words", () => smoke.said(one, "Slowly."));
    await smoke.lets("restart");
    await smoke.until("the break", () => scope.read(link) is! Up);
    await smoke.lets("longer");
    await smoke.until("the link again", () => scope.read(link) is Up);
    await smoke.until(
      "the whole turn",
      () => smoke.said(one, "At last.") && smoke.idle(one),
    );
    final ids = smoke.items(one).map((item) => item.id);
    expect(ids.toISet().length, ids.length, reason: "nothing is there twice");
    await tabFocused(scope, shell).settled;
    await smoke.until(
      "the terminal again",
      () => scope.read(shells)[shell] is Live,
    );
    await smoke.types(shell, r"echo is-$kept", "is-still");

    await tester.pumpWidget(const SizedBox.shrink());
    await smoke.rest(200);
  }, timeout: const Timeout(Duration(minutes: 8)));
}
