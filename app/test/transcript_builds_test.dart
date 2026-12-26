import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/item_view.dart";
import "package:desk/claude/widget/transcript_list.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/events.pb.dart" as wire;
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fixnum/fixnum.dart";
import "package:flutter/gestures.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:gpt_markdown/gpt_markdown.dart";
import "package:material_ui/material_ui.dart";

final fed = Event<wire.Event>();

extension on int {
  Item get item => switch (this % 5) {
    0 => Item(
      id: "$this",
      content: .userText("Question $this about the layout tree"),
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
            for (var line = 0; line < 30; line++)
              if (line.isEven) "-  old line $line" else "+  new line $line",
          ].join("\n"),
        ),
      ),
    ),
    3 => Item(id: "$this", content: .thinking("Weighing option $this")),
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

final class _Counts {
  final Map<String, int> items = {};
  final Map<String, int> markdowns = {};

  int get markdown => markdowns.length;

  void reset() {
    items.clear();
    markdowns.clear();
  }

  int get total => items.values.fold(0, (sum, count) => sum + count);
}

extension Settle on WidgetTester {
  Future<void> settle() async {
    for (var frame = 0; frame < 20; frame++) {
      await pump(const Duration(milliseconds: 16));
    }
  }
}

void main() {
  testWidgets("a delta rebuilds only its item; scrolling never rebuilds one", (
    tester,
  ) async {
    final items = [
      for (var at = 0; at < 499; at++) at.item,
      Item(id: "live", content: const .assistantText("Streaming ")),
    ];
    final start = Transcript.loaded(
      state: ClaudeTabState(tabId: "t", turn: TurnState.TURN_STATE_WORKING),
      items: items.lock,
      sequence: 1,
    );
    final store = Store<Transcript>.accum((ctx) {
      ctx.on(fed).set((event) => ctx.current.applied(event));
      return start;
    });
    final counts = _Counts();
    debugOnRebuildDirtyWidget = (element, _) {
      switch (element.widget) {
        case final ItemView view:
          counts.items.update(view.item.id, (n) => n + 1, ifAbsent: () => 1);
        case GptMarkdown():
          counts.markdowns["${counts.markdowns.length}"] = 1;
      }
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    tester.view
      ..physicalSize = const Size(800, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            transcripts.overrideWith(
              Store.derive((source) => IMap({"t": store(source)})),
            ),
          },
        ),
        child: const MaterialApp(
          home: Material(child: TranscriptList(tab: "t", query: null)),
        ),
      ),
    );
    await tester.settle();
    final scope = Caffeine.of(tester.element(find.byType(TranscriptList)));
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(position.pixels, position.maxScrollExtent);

    var sequence = 2;
    Future<void> delta(String text) async {
      await scope
          .fire(
            fed,
            wire.Event(
              sequence: Int64(sequence++),
              kind: .textDelta(
                wire.TextDelta(tabId: "t", itemId: "live", text: text),
              ),
            ),
          )
          .settled;
      await tester.pump(const Duration(milliseconds: 16));
    }

    for (var at = 0; at < 20; at++) {
      counts.reset();
      await delta("word $at, ");
      expect(counts.items.keys, everyElement("live"));
      expect(counts.total, lessThanOrEqualTo(1));
      expect(counts.markdown, lessThanOrEqualTo(1));
    }

    counts.reset();
    await scope
        .fire(
          fed,
          wire.Event(
            sequence: Int64(sequence++),
            kind: .item(wire.ItemChanged(tabId: "t", item: 500.item)),
          ),
        )
        .settled;
    await tester.pump(const Duration(milliseconds: 16));
    expect(counts.items.keys, everyElement("500"));

    await tester.settle();
    expect(position.pixels, position.maxScrollExtent);

    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    final center = tester.getCenter(find.byType(TranscriptList));
    tester.binding.handlePointerEvent(mouse.hover(center));
    counts.reset();
    final before = position.pixels;
    tester.binding.handlePointerEvent(mouse.scroll(const Offset(0, -600)));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 32));
    final firstFrame = before - position.pixels;
    expect(firstFrame, greaterThan(0));
    expect(firstFrame, lessThan(600));
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(before - position.pixels, closeTo(600, 1));
    expect(counts.items.values, everyElement(1));
    expect(counts.total, lessThan(20));

    final held = position.pixels;
    for (var at = 0; at < 10; at++) {
      await delta("more $at ");
    }
    await tester.settle();
    expect(position.pixels, held);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
