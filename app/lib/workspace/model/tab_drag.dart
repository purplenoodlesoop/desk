/// A tab being dragged: its id on its own machine, and its name in the
/// window, which is this Mac's, so it can be dropped beside a tab of any
/// machine.
final class TabDrag {
  const TabDrag({required this.tab, required this.leaf});

  final String tab;
  final String leaf;
}
