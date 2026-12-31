import "package:desk/claude/model/labels.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/widget/selectable.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/claude/widget/transcript_scroller.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

typedef TranscriptFeed = ({
  IList<Item> items,
  bool streaming,
  bool earlier,
  bool canBringBack,
});

class TranscriptList extends TabWatch<TranscriptFeed?> {
  const TranscriptList({required super.tab, required this.query, super.key});

  final String? query;

  @override
  TranscriptFeed? pick(IMap<String, Transcript> value) {
    final transcript = value[tab]?.seen;
    if (transcript == null) {
      return null;
    }
    final state = transcript.state;
    final items = transcript.items;
    return (
      items: items,
      earlier: transcript.earlier,
      canBringBack: state.canBringBack,
      streaming:
          state.turn == TurnState.TURN_STATE_WORKING &&
          state.duringTurn &&
          items.isNotEmpty &&
          items.last.content is ItemContentAssistantText,
    );
  }

  @override
  bool same(TranscriptFeed? before, TranscriptFeed? after) =>
      identical(before?.items, after?.items) &&
      before?.streaming == after?.streaming &&
      before?.earlier == after?.earlier &&
      before?.canBringBack == after?.canBringBack;

  @override
  Widget show(BuildContext context, TranscriptFeed? value) => value == null
      ? const SizedBox.shrink()
      : Selectable(
          tab: tab,
          child: TranscriptScroller(
            key: ValueKey(query ?? ""),
            tab: tab,
            items: value.items,
            streaming: value.streaming,
            earlier: value.earlier,
            canBringBack: value.canBringBack,
            query: query,
          ),
        );
}
