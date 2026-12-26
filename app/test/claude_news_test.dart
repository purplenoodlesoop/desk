import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/app/theme.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/status/model/claude_news.dart";
import "package:desk/status/model/news_bell.dart";
import "package:desk/status/model/told_news.dart";
import "package:desk/status/store/claude_news.dart";
import "package:desk/status/store/status.dart";
import "package:desk/status/widget/claude_news_lines.dart";
import "package:desk/status/widget/usage_card.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart";

final _next = Event<StatusSnapshot>(debugLabel: "next status");

final class _Bell implements NewsBell {
  final heard = <String>[];

  @override
  void ring(String id, {required String title, required String body}) =>
      heard.add("$id: $title");

  @override
  void hush(String id) => heard.add("$id is gone");
}

ClaudeNews _news(String id, [ClaudeNewsKind? kind]) => ClaudeNews(
  id: id,
  kind: kind ?? ClaudeNewsKind.CLAUDE_NEWS_KIND_DIFFERENT,
  version: "2.2.0",
  findings: ["it doesn't say when a turn has ended"],
);

StatusSnapshot _status(List<ClaudeNews> news) => StatusSnapshot(
  claudeCheck: ClaudeCheck(
    version: "2.2.0",
    checkedAt: Timestamp.fromDateTime(DateTime.now()),
    isAsExpected: news.isEmpty,
    news: news,
  ),
);

Scope _forge(
  StatusSnapshot first, {
  required Directory folder,
  required NewsBell bell,
  List<String>? asked,
}) => Scope(
  overrides: {
    link.overrideWith(Store.accum((_) => const Link.up())),
    remoteMachine.overrideWith(Store.accum((_) => "forge")),
    status.overrideWith(
      Store.accum((ctx) {
        ctx.on(_next).set((next) => next);
        return first;
      }),
    ),
    newsBell.overrideWith(Store.accum((_) => bell)),
    // Never the owner's own folder.
    toldNews.overrideWith(Store.accum((_) => ToldNews(() async => folder))),
    if (asked != null)
      fault.overrideWith(
        Store<Fault?>.accum((ctx) {
          ctx.on(call).run((request) => asked.add(request.what));
          return null;
        }),
      ),
  },
);

/// Waits for what is written to a file on the way, however slow the machine.
Future<void> _until(bool Function() isSo) async {
  final watch = Stopwatch()..start();
  while (!isSo() && watch.elapsed < const Duration(seconds: 20)) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync("told"));
  tearDown(() => folder.deleteSync(recursive: true));

  test("the system tells of each finding once, also after a new start, and "
      "takes it back when it is gone", () async {
    final bell = _Bell();
    Scope start(StatusSnapshot first) =>
        _forge(first, bell: bell, folder: folder)..read(claudeNews);

    final app = start(StatusSnapshot());
    await pumpEventQueue();
    expect(bell.heard, isEmpty);
    await app.fire(_next, _status([_news("a")])).settled;
    await app.fire(_next, _status([_news("a")])).settled;
    await _until(() => bell.heard.isNotEmpty);
    expect(bell.heard, ["a: Claude Code has changed on forge"]);
    app.dispose();

    final again = start(_status([_news("a")]));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(bell.heard, hasLength(1));
    await again
        .fire(
          _next,
          _status([_news("b", ClaudeNewsKind.CLAUDE_NEWS_KIND_TRIAL)]),
        )
        .settled;
    await _until(() => bell.heard.length > 2);
    expect(bell.heard.skip(1), [
      "a is gone",
      "b: Trial: Claude Code has changed on forge",
    ]);
    again.dispose();
  });

  test("the last check is told in a line, and one that never ran too", () {
    final now = DateTime(2026, 12, 25, 18);
    final at = Timestamp.fromDateTime(DateTime(2026, 12, 25, 14, 3));
    expect(ClaudeCheck().line(now), "Claude Code not checked yet");
    expect(
      ClaudeCheck(
        version: "2.1.0",
        checkedAt: at,
        isAsExpected: true,
      ).line(now),
      "Claude Code 2.1.0 checked 14:03: as expected",
    );
    expect(
      ClaudeCheck(
        version: "2.1.0",
        checkedAt: at,
        waitingVersion: "2.2.0",
        waitingFor: "a limit of the plan is reached",
      ).line(now),
      "Claude Code 2.1.0 checked 14:03: something changed · "
      "2.2.0 still to be checked: a limit of the plan is reached",
    );
  });

  testWidgets("a finding stands in a line until it is dismissed, and the card "
      "calls up a trial", (tester) async {
    final asked = <String>[];
    final forge =
        _forge(
            _status([_news("a")]),
            bell: _Bell(),
            folder: folder,
            asked: asked,
          )
          ..read(fault)
          ..read(claudeNews);
    addTearDown(forge.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: Brightness.dark.desk,
        home: Material(
          child: Caffeine(
            scopeFactory: (_) => forge,
            child: const Column(
              children: [ClaudeNewsLines(), UsageCard(onlyKnown: true)],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining("Claude Code 2.2.0 no longer does"),
      findsOneWidget,
    );
    await tester.tap(find.text("Dismiss"));
    await tester.pumpAndSettle();
    expect(asked, ["dismiss it"]);
    await tester.tap(find.textContaining("Claude Code 2.2.0 checked"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Show a trial finding"));
    await tester.pumpAndSettle();
    expect(asked, ["dismiss it", "show a trial finding"]);
    await forge.fire(_next, _status([])).settled;
    await tester.pumpAndSettle();
    expect(find.text("Dismiss"), findsNothing);
  });
}
