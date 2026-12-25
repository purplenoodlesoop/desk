import "package:caffeine/caffeine.dart";
import "package:desk/app/theme.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/status_line.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

final _next = Event<ClaudeTabState>(debugLabel: "next state");

IMap<String, Transcript> _told(ClaudeTabState state) => IMap({
  "a": Transcript.loaded(
    sequence: 1,
    state: state,
    items: const IListConst([]),
  ),
});

ClaudeTabState _works(String thought) => ClaudeTabState(
  tabId: "a",
  turn: TurnState.TURN_STATE_WORKING,
  liveness: Liveness(phase: Phase.PHASE_THINKING, thought: thought),
);

final _rests = ClaudeTabState(tabId: "a", turn: TurnState.TURN_STATE_IDLE);

void main() {
  testWidgets("the line bears a change there and back while it still fades", (
    tester,
  ) async {
    final scope = Scope(
      overrides: {
        transcripts.overrideWith(
          Store.accum((ctx) {
            ctx.on(_next, (state) async* {
              yield _told(state);
            });
            return _told(_works("one"));
          }),
        ),
      },
    );
    addTearDown(scope.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: Brightness.dark.desk,
        home: Material(
          child: Caffeine(
            scopeFactory: (_) => scope,
            child: const StatusLine(tab: "a"),
          ),
        ),
      ),
    );
    Future<void> tell(ClaudeTabState state) async {
      await scope.fire(_next, state);
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.takeException(), isNull);
    }

    // The thought alone, and then the whole line.
    await tell(_works("two"));
    await tell(_works("one"));
    await tell(_rests);
    await tell(_works("one"));
    await tell(_rests);
    await tell(_works("one"));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("one"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
