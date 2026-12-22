import "dart:async";

import "package:desk/claude/store/composers.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter/gestures.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// A tab's transcript, whose text can be selected and copied.
///
/// Selecting needs the keyboard for as long as the selection lasts, so a
/// press here that also brings the tab to the front keeps it. When that press
/// turns out to be a plain click, the tab's input box gets the keyboard, once
/// a second click can no longer make it a double click.
class Selectable extends StatefulWidget {
  const Selectable({required this.tab, required this.child, super.key});

  final String tab;
  final Widget child;

  @override
  State<Selectable> createState() => _SelectableState();
}

class _SelectableState extends State<Selectable> {
  final _focus = FocusNode(debugLabel: "transcript");
  var _arriving = false;
  var _selected = false;
  Timer? _settling;

  @override
  void dispose() {
    _settling?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent _) {
    _settling?.cancel();
    // The phone has no window to bring a tab to the front of, and a keyboard
    // that comes up only for a tap on the input box.
    final window = context.state(workspace, listen: false);
    _arriving |=
        window.shownTabs.contains(widget.tab) &&
        window.focusedTab != widget.tab;
  }

  void _up(PointerUpEvent _) {
    if (_arriving) {
      _settling = Timer(kDoubleTapTimeout, _settled);
    }
  }

  void _settled() {
    _arriving = false;
    if (!_selected && _focus.hasFocus) {
      context.state(composers, listen: false)[widget.tab]?.focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerUp: _up,
    child: SelectionArea(
      focusNode: _focus,
      onSelectionChanged: (content) =>
          _selected = content?.plainText.isNotEmpty ?? false,
      child: widget.child,
    ),
  );
}
