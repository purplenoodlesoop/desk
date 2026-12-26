import "dart:async";
import "dart:convert";
import "dart:developer";

import "package:caffeine/caffeine.dart";
import "package:desk/app/app.dart";
import "package:desk/app/desk_binding.dart";
import "package:desk/app/dev_snapshot.dart";
import "package:desk/attention/store/notifier.dart";
import "package:desk/attention/store/report.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Split, Tab;

import "../shots/scene.dart";

final streamed = Event<String>();

final stepped = Event<int>();

extension on int {
  Item get item => switch (this % 6) {
    0 => Item(
      id: "$this",
      content: .userText(
        this % 4 == 0
            ? "Question $this: why does the layout tree keep two focus "
                  "owners when a tab is split, and what happens to the "
                  "composer's draft when the split closes? Please check the "
                  "store and the widget, then propose the smallest fix."
            : "Question $this about the layout tree",
      ),
    ),
    1 => Item(
      id: "$this",
      content: .assistantText(
        "## Step $this\n\nThe **tree** keeps one focus.\n\n"
        "- first point\n- second point with `code`\n\n"
        "```dart\nfinal value = $this;\n```\n",
      ),
    ),
    2 => Item(
      id: "$this",
      content: .toolCall(
        ToolCall(
          toolUseId: "t$this",
          name: "Edit",
          summary: "lib/file_$this.dart",
          done: true,
          diff: [
            "--- a",
            "+++ b",
            for (var line = 0; line < 12; line++)
              if (line.isEven) "-  old line $line" else "+  new line $line",
          ].join("\n"),
        ),
      ),
    ),
    3 => Item(id: "$this", content: .thinking("Weighing option $this")),
    4 => Item(
      id: "$this",
      content: .assistantText(
        "Checked it. ${"The change is small and local. " * 8}",
      ),
    ),
    _ => Item(
      id: "$this",
      content: .toolCall(
        ToolCall(
          toolUseId: "t$this",
          name: "Bash",
          summary: "nix flake check",
          result: "ok",
          done: true,
        ),
      ),
    ),
  };
}

final class DevScene {
  const DevScene();

  static const tab = "desk/focus";

  Scope get scope => Scope(
    overrides: {
      link.overrideWith(Store.accum((_) => const Link.up())),
      workspace.overrideWith(Store.accum((_) => layout)),
      status.overrideWith(Store.accum((_) => const Scene().status)),
      transcripts.overrideWith(sceneTranscripts),
      notifier.overrideWith(Store.accum((_) => 0)),
      shownSidebar.overrideWith(Store.accum((_) => layout.sidebar)),
      refusedTabs.overrideWith(Store.accum((_) => const ISetConst<String>({}))),
      viewReport.overrideWith(Store.accum((_) => ReportViewRequest())),
      models.overrideWith(Store.accum((_) => const Scene().models)),
      sessions.overrideWith(
        Store.accum((_) => const IMapConst<String, IList<SessionSummary>>({})),
      ),
      shells.overrideWith(
        Store.accum((_) => const IMapConst<String, Feed>({})),
      ),
    },
  );

  Transcript get start => Transcript.loaded(
    state: ClaudeTabState(tabId: tab, turn: TurnState.TURN_STATE_WORKING),
    items: [for (var at = 0; at < 300; at++) at.item].lock,
    sequence: 1,
  );

  WorkspaceSnapshot get layout => WorkspaceSnapshot(
    projects: [
      Project(
        id: "desk",
        name: "desk",
        folder: "/Users/you/src/desk",
        tabs: [const Scene().claude(tab, "scroll")],
        focusedTab: tab,
      ),
    ],
    window: WindowLayout(
      root: Split(node: const .leaf(tab)),
      focusedTab: tab,
    ),
  );

  Transcript grown(Transcript transcript, String text) => switch (transcript) {
    Loaded(:final items) when items.last.content is ItemContentAssistantText =>
      transcript.copyWith(
        items: items.replace(
          items.length - 1,
          Item(
            id: items.last.id,
            content: .assistantText(
              (items.last.content as ItemContentAssistantText).assistantText +
                  text,
            ),
          ),
        ),
      ),
    Loaded(:final items) => transcript.copyWith(
      items: items.add(
        Item(id: "live${items.length}", content: .assistantText(text)),
      ),
    ),
    _ => transcript,
  };

  Transcript stepped(Transcript transcript, int at) => switch (transcript) {
    Loaded(:final items) => transcript.copyWith(
      items: items.add((1000 + at).item),
    ),
    _ => transcript,
  };
}

final sceneTranscripts = Store<IMap<String, Transcript>>.accum((ctx) {
  ctx
    ..on(streamed).parallel((text) async* {
      final now = ctx.current[DevScene.tab];
      if (now != null) {
        yield (state) =>
            state.add(DevScene.tab, const DevScene().grown(now, text));
      }
    })
    ..on(stepped).parallel((at) async* {
      final now = ctx.current[DevScene.tab];
      if (now != null) {
        yield (state) =>
            state.add(DevScene.tab, const DevScene().stepped(now, at));
      }
    });
  return IMap({DevScene.tab: const DevScene().start});
});

void main() {
  DeskBinding();
  const scene = DevScene();
  final scope = scene.scope;
  registerExtension("ext.desk.stream", (method, parameters) async {
    final millis = int.parse(parameters["ms"] ?? "3000");
    final every = int.parse(parameters["every"] ?? "40");
    final clock = Stopwatch()..start();
    var at = 0;
    while (clock.elapsedMilliseconds < millis) {
      await Future<void>.delayed(Duration(milliseconds: every));
      at++;
      await scope.fire(streamed, "word $at, and more words ").settled;
      if (at % 25 == 0) {
        await scope.fire(stepped, at).settled;
      }
    }
    return ServiceExtensionResponse.result(jsonEncode({"deltas": at}));
  });
  runApp(
    Caffeine(
      scopeFactory: (_) => scope,
      child: const DevSnapshot(child: DeskApp()),
    ),
  );
}
