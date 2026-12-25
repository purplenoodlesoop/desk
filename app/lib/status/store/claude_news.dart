import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/status/model/claude_news.dart";
import "package:desk/status/model/news_bell.dart";
import "package:desk/status/model/told_news.dart";
import "package:desk/status/store/status.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// Takes a line about Claude Code away, by its id, on every device.
final claudeNewsDismissed = Event<String>(debugLabel: "claudeNewsDismissed");

/// Calls up a trial finding, to see once what a real one looks like.
final claudeNewsTried = Event<void>(debugLabel: "claudeNewsTried");

final newsBell = Store<NewsBell>.accum(
  (_) => const NewsBell(),
  debugLabel: "newsBell",
);

final toldNews = Store<ToldNews>.accum(
  (_) => ToldNews.instance,
  debugLabel: "toldNews",
);

final _looked = Event<void>(debugLabel: "claudeNewsLooked");

/// The ids of what this machine's deskd tells of its Claude Code. Each is
/// told by the system once, and no longer when it is gone.
final claudeNews = Store<ISet<String>>.accum((ctx) {
  Stream<ISet<String>> look(StatusSnapshot now) async* {
    final machine = remoteMachine(ctx) ?? Machine.thisMac;
    final news = now.claudeCheck.news;
    final ids = news.map((one) => one.id).toISet();
    final before = ctx.current;
    if (ids != before) {
      yield ids;
    }
    before.removeAll(ids).forEach(newsBell(ctx).hush);
    for (final one in news) {
      if (!before.contains(one.id) && await toldNews(ctx).claim(one.id)) {
        newsBell(ctx).ring(one.id, title: one.title(machine), body: one.body);
      }
    }
  }

  ctx
    ..on(status, look)
    ..on(_looked, (_) => look(status(ctx)))
    ..on(claudeNewsDismissed, (id) async* {
      unawaited(
        call(
          ctx,
          Call(
            "dismiss it",
            (desk) =>
                desk.status.dismissClaudeNews(DismissClaudeNewsRequest(id: id)),
          ),
        ),
      );
    })
    ..on(claudeNewsTried, (_) async* {
      unawaited(
        call(
          ctx,
          Call(
            "show a trial finding",
            (desk) => desk.status.tryClaudeNews(TryClaudeNewsRequest()),
          ),
        ),
      );
    });
  unawaited(_looked(ctx));
  return const ISetConst({});
}, debugLabel: "claudeNews");
