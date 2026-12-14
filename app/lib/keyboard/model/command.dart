import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

enum Command {
  addProject(
    "Add a project",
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
  cardRight(
    "New project card to the right",
    "⌘⌥D",
    SingleActivator(LogicalKeyboardKey.keyD, meta: true, alt: true),
  ),
  cardBelow(
    "New project card below",
    "⌘⌥⇧D",
    SingleActivator(
      LogicalKeyboardKey.keyD,
      meta: true,
      alt: true,
      shift: true,
    ),
  ),
  closeCard(
    "Close the project card",
    "⌘⌥W",
    SingleActivator(LogicalKeyboardKey.keyW, meta: true, alt: true),
  ),
  newClaude(
    "New Claude session",
    "⌘T",
    SingleActivator(LogicalKeyboardKey.keyT, meta: true),
  ),
  newShell(
    "New shell",
    "⌘⇧T",
    SingleActivator(LogicalKeyboardKey.keyT, meta: true, shift: true),
  ),
  claudeRight(
    "New Claude tab to the right",
    "⌘D",
    SingleActivator(LogicalKeyboardKey.keyD, meta: true),
  ),
  claudeBelow(
    "New Claude tab below",
    "⌘⇧D",
    SingleActivator(LogicalKeyboardKey.keyD, meta: true, shift: true),
  ),
  shellRight(
    "New shell tab to the right",
    "⌘E",
    SingleActivator(LogicalKeyboardKey.keyE, meta: true),
  ),
  shellBelow(
    "New shell tab below",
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
    "Focus the tab to the left",
    "⌘⌥←",
    SingleActivator(LogicalKeyboardKey.arrowLeft, meta: true, alt: true),
  ),
  focusRight(
    "Focus the tab to the right",
    "⌘⌥→",
    SingleActivator(LogicalKeyboardKey.arrowRight, meta: true, alt: true),
  ),
  focusUp(
    "Focus the tab above",
    "⌘⌥↑",
    SingleActivator(LogicalKeyboardKey.arrowUp, meta: true, alt: true),
  ),
  focusDown(
    "Focus the tab below",
    "⌘⌥↓",
    SingleActivator(LogicalKeyboardKey.arrowDown, meta: true, alt: true),
  ),
  zoomTab(
    "Zoom the tab",
    "⌘↩",
    SingleActivator(LogicalKeyboardKey.enter, meta: true),
  ),
  zoomCard(
    "Zoom the project card",
    "⌘⇧↩",
    SingleActivator(LogicalKeyboardKey.enter, meta: true, shift: true),
  ),
  closeTab(
    "Close the tab",
    "⌘W",
    SingleActivator(LogicalKeyboardKey.keyW, meta: true),
  ),
  palette(
    "Palette",
    "⌘K",
    SingleActivator(LogicalKeyboardKey.keyK, meta: true),
  ),
  nextNeedingYou(
    "Show the next tab that needs you",
    "⌘J",
    SingleActivator(LogicalKeyboardKey.keyJ, meta: true),
  ),
  sidebar(
    "Pin the sidebar, or hide it until the pointer reaches the left edge",
    "⌘B",
    SingleActivator(LogicalKeyboardKey.keyB, meta: true),
  ),
  find(
    "Find in the tab",
    "⌘F",
    SingleActivator(LogicalKeyboardKey.keyF, meta: true),
  );

  const Command(this.label, this.keys, this.activator);

  final String label;
  final String keys;
  final SingleActivator activator;
}
