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
final claudeNewsDismissed = Event<String>();

/// Calls up a trial finding, to see once what a real one looks like.
final claudeNewsTried = Event<void>();

/// Null where something else tells the owner: the window on a phone.
final newsBell = Store<NewsBell?>.accum((_) => const NewsBell());

final toldNews = Store<ToldNews>.accum((_) => ToldNews.instance);

final _looked = Event<void>(debugLabel: "claudeNewsLooked");

/// The ids of what this machine's deskd tells of its Claude Code. Each is
/// told by the system once, and no longer when it is gone.
final claudeNews = Store<ISet<String>>.accum((ctx) {
  Stream<Edit<ISet<String>>> look(StatusSnapshot now) async* {
    final machine = remoteMachine(ctx) ?? Machine.thisMac;
    final news = now.claudeCheck.news;
    final ids = news.map((one) => one.id).toISet();
    final before = ctx.current;
    if (ids != before) {
      yield (_) => ids;
    }
    final bell = newsBell(ctx);
    if (bell == null) {
      return;
    }
    before.removeAll(ids).forEach(bell.hush);
    for (final one in news) {
      if (!before.contains(one.id) && await toldNews(ctx).claim(one.id)) {
        bell.ring(one.id, title: one.title(machine), body: one.body);
      }
    }
  }

  ctx
    ..on(status).parallel(look)
    ..on(_looked).parallel((_) => look(status(ctx)))
    ..on(claudeNewsDismissed).run(
      (id) => call(
        ctx,
        Call(
          "dismiss it",
          (desk) =>
              desk.status.dismissClaudeNews(DismissClaudeNewsRequest(id: id)),
        ),
      ),
    )
    ..on(claudeNewsTried).run(
      (_) => call(
        ctx,
        Call(
          "show a trial finding",
          (desk) => desk.status.tryClaudeNews(TryClaudeNewsRequest()),
        ),
      ),
    );
  _looked(ctx);
  return const ISetConst({});
});
