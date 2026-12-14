import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:material_ui/material_ui.dart";

final focusFollower = Store<String>.accum((ctx) {
  ctx.on(workspace, (snapshot) async* {
    final tab = snapshot.focusedTab;
    if (tab == ctx.current) {
      return;
    }
    yield tab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final node = composers(ctx)[tab]?.focus ?? shells(ctx)[tab]?.node;
      node?.requestFocus();
    });
  });
  return "";
}, debugLabel: "focusFollower");
