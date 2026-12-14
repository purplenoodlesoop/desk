import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final refusedTabs = Store<ISet<String>>.derive(
  (source) => transcripts(source).entries
      .where((entry) {
        final state = entry.value.known;
        return state != null &&
            (state.failure.isNotEmpty ||
                state.turn == TurnState.TURN_STATE_FAILED);
      })
      .map((entry) => entry.key)
      .toISet(),
  debugLabel: "refusedTabs",
);
