import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";

final _tabSeen = Event<String>(debugLabel: "tabSeen");

/// Tells a machine that the tab open on the phone is read, so a turn that
/// finished in it shows as unseen nowhere. The machine's own window, and what
/// it sees, is left alone.
final phoneSeen = Store<bool>.accum((ctx) {
  void look() {
    final tab = reading(ctx);
    if (tab != null &&
        windowFocused(ctx) &&
        workspace(ctx).tab(tab)?.attention == Attention.ATTENTION_UNSEEN) {
      unawaited(_tabSeen(ctx, tab));
    }
  }

  ctx
    ..on(reading, (_) async* {
      look();
    })
    ..on(windowFocused, (_) async* {
      look();
    })
    ..on(workspace, (_) async* {
      look();
    })
    ..on(_tabSeen, (tab) async* {
      try {
        await desk(ctx).workspace.markSeen(MarkSeenRequest(tabIds: [tab]));
      } on Object catch (_) {
        // Said again with the next change, or once the link is back.
        return;
      }
    }, concurrency: Concurrency.drop);
  return true;
}, debugLabel: "phoneSeen");
