import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

/// Asks for a command from inside something that takes keys itself, such as
/// a terminal.
class CommandIntent extends Intent {
  const CommandIntent(this.command);

  final Command command;
}

enum Command {
  addProject(
    "Add project",
    "⌘N",
    SingleActivator(LogicalKeyboardKey.keyN, meta: true),
  ),
  previousProject(
    "Previous project",
    "⌘[",
    SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true),
  ),
  nextProject(
    "Next project",
    "⌘]",
    SingleActivator(LogicalKeyboardKey.bracketRight, meta: true),
  ),
  newClaude(
    "New Claude",
    "⌘T",
    SingleActivator(LogicalKeyboardKey.keyT, meta: true),
  ),
  newShell(
    "New shell",
    "⌘⇧T",
    SingleActivator(LogicalKeyboardKey.keyT, meta: true, shift: true),
  ),
  claudeRight(
    "Claude right",
    "⌘D",
    SingleActivator(LogicalKeyboardKey.keyD, meta: true),
  ),
  claudeBelow(
    "Claude below",
    "⌘⇧D",
    SingleActivator(LogicalKeyboardKey.keyD, meta: true, shift: true),
  ),
  shellRight(
    "Shell right",
    "⌘E",
    SingleActivator(LogicalKeyboardKey.keyE, meta: true),
  ),
  shellBelow(
    "Shell below",
    "⌘⇧E",
    SingleActivator(LogicalKeyboardKey.keyE, meta: true, shift: true),
  ),
  previousTab(
    "Previous tab",
    "⌘⇧[",
    SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true, shift: true),
  ),
  nextTab(
    "Next tab",
    "⌘⇧]",
    SingleActivator(LogicalKeyboardKey.bracketRight, meta: true, shift: true),
  ),
  focusLeft(
    "Focus left",
    "⌘⌥←",
    SingleActivator(LogicalKeyboardKey.arrowLeft, meta: true, alt: true),
  ),
  focusRight(
    "Focus right",
    "⌘⌥→",
    SingleActivator(LogicalKeyboardKey.arrowRight, meta: true, alt: true),
  ),
  focusUp(
    "Focus up",
    "⌘⌥↑",
    SingleActivator(LogicalKeyboardKey.arrowUp, meta: true, alt: true),
  ),
  focusDown(
    "Focus down",
    "⌘⌥↓",
    SingleActivator(LogicalKeyboardKey.arrowDown, meta: true, alt: true),
  ),
  focusNext(
    "Focus next",
    "⌃⇥",
    SingleActivator(LogicalKeyboardKey.tab, control: true),
  ),
  focusPrevious(
    "Focus previous",
    "⌃⇧⇥",
    SingleActivator(LogicalKeyboardKey.tab, control: true, shift: true),
  ),
  zoomTab(
    "Zoom tab",
    "⌘↩",
    SingleActivator(LogicalKeyboardKey.enter, meta: true),
  ),
  hideTab(
    "Hide tab",
    "⌘W",
    SingleActivator(LogicalKeyboardKey.keyW, meta: true),
  ),
  closeTab(
    "Close tab",
    "⌘⇧W",
    SingleActivator(LogicalKeyboardKey.keyW, meta: true, shift: true),
  ),
  palette(
    "Palette",
    "⌘K",
    SingleActivator(LogicalKeyboardKey.keyK, meta: true),
  ),
  nextNeedingYou(
    "Next waiting",
    "⌘J",
    SingleActivator(LogicalKeyboardKey.keyJ, meta: true),
  ),
  sidebar(
    "Pin sidebar",
    "⌘B",
    SingleActivator(LogicalKeyboardKey.keyB, meta: true),
  ),
  theme(
    "Theme",
    "⌘⇧L",
    SingleActivator(LogicalKeyboardKey.keyL, meta: true, shift: true),
  ),
  find("Find", "⌘F", SingleActivator(LogicalKeyboardKey.keyF, meta: true)),
  shortcuts(
    "Shortcuts",
    "⌘/",
    SingleActivator(LogicalKeyboardKey.slash, meta: true),
  );

  const Command(this.label, this.keys, this.activator);

  final String label;
  final String keys;
  final SingleActivator activator;

  /// Whether the command moves across the window rather than acting on the
  /// focused tab's machine: the window and its sidebar are this Mac's.
  bool get onWindow => switch (this) {
    sidebar ||
    focusLeft ||
    focusRight ||
    focusUp ||
    focusDown ||
    focusNext ||
    focusPrevious => true,
    _ => false,
  };

  /// The commands a terminal would otherwise send to its shell as Control
  /// keys.
  static final Map<ShortcutActivator, Intent> overTerminal = {
    for (final command in values)
      if (command.activator.control) command.activator: CommandIntent(command),
  };
}
