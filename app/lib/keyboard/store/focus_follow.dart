import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/tab_card.dart";
import "package:material_ui/material_ui.dart";

/// Whether the keyboard is already somewhere in this tab: in its find field,
/// or on text being selected, which would be lost with it.
bool _holds(String tab) =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<TabCard>()
        ?.tabId ==
    tab;

final focusFollower = Store<String>.accum((ctx) {
  // A name being edited keeps the keyboard; the tab gets it once that ends.
  var owed = false;

  void follow(String tab) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      owed = renaming(ctx) != null;
      if (!owed && !_holds(tab)) {
        final node = composers(ctx)[tab]?.focus ?? shells(ctx)[tab]?.node;
        node?.requestFocus();
      }
    });
  }

  ctx
    ..on(workspace, (snapshot) async* {
      final tab = snapshot.focusedTab;
      if (tab == ctx.current) {
        return;
      }
      yield tab;
      follow(tab);
    })
    ..on(renaming, (what) async* {
      if (what == null && owed) {
        follow(ctx.current);
      }
    });
  return "";
}, debugLabel: "focusFollower");
