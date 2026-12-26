import "dart:math";

import "package:desk/claude/model/transcript.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/events.pb.dart" as wire;
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fixnum/fixnum.dart";
import "package:flutter_test/flutter_test.dart";

extension on Random {
  wire.Event event(int sequence) {
    final id = "item-${nextInt(5)}";
    final event = wire.Event(sequence: Int64(sequence));
    switch (nextInt(4)) {
      case 0:
        event.kind = .item(
          wire.ItemChanged(
            tabId: "tab",
            item: Item(id: id, content: .assistantText("text $sequence ")),
          ),
        );
      case 1:
        event.kind = .item(
          wire.ItemChanged(
            tabId: "tab",
            item: Item(id: id, content: .thinking("thought $sequence ")),
          ),
        );
      case 2:
        event.kind = .claudeState(
          ClaudeTabState(tabId: "tab", model: "model-$sequence"),
        );
      default:
        event.kind = .textDelta(
          wire.TextDelta(tabId: "tab", itemId: id, text: "+$sequence"),
        );
    }
    return event;
  }
}

void main() {
  test(
    "history plus the events around it folds to what every event folds to",
    () {
      for (var seed = 0; seed < 400; seed++) {
        final random = Random(seed);
        final count = random.nextInt(30);
        final events = IList([
          for (var at = 1; at <= count; at++) random.event(at),
        ]);
        final everything = events.fold<Transcript>(
          Transcript.loaded(
            state: ClaudeTabState(tabId: "tab"),
            items: const IListConst([]),
            sequence: 0,
          ),
          (transcript, event) => transcript.applied(event),
        );
        final cut = count == 0 ? 0 : random.nextInt(count + 1);
        final asked = random.nextInt(cut + 1);
        final early = cut + random.nextInt(count - cut + 1);
        final atCut = events
            .take(cut)
            .fold<Transcript>(
              Transcript.loaded(
                state: ClaudeTabState(tabId: "tab"),
                items: const IListConst([]),
                sequence: 0,
              ),
              (transcript, event) => transcript.applied(event),
            );
        final history = switch (atCut) {
          Loaded(:final state, :final items) => HistoryResponse(
            items: items,
            state: state,
            sequence: Int64(cut),
          ),
          _ => HistoryResponse(),
        };
        final beforeAsking = events
            .take(asked)
            .fold<Transcript>(
              const Transcript.unloaded(),
              (transcript, event) => transcript.applied(event),
            );
        final whileLoading = events
            .getRange(asked, early)
            .fold(
              beforeAsking.loading,
              (transcript, event) => transcript.applied(event),
            );
        final replayed = events
            .skip(early)
            .fold(
              whileLoading.withHistory(history),
              (transcript, event) => transcript.applied(event),
            );
        expect(replayed, everything, reason: "seed $seed");
      }
    },
  );
}
