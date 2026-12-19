import "package:desk/app/motion.dart";
import "package:material_ui/material_ui.dart";

class MenuEntry extends StatefulWidget {
  const MenuEntry({
    required this.onPressed,
    required this.child,
    this.trailing,
    this.closeOnActivate = true,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Widget? trailing;
  final bool closeOnActivate;

  @override
  State<MenuEntry> createState() => _MenuEntryState();
}

class _MenuEntryState extends State<MenuEntry> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _states,
    builder: (context, states, child) => AnimatedScale(
      scale: states.contains(WidgetState.pressed) ? Motion.pressedScale : 1,
      duration: Motion.press.duration,
      curve: Motion.curve,
      child: child,
    ),
    child: MenuItemButton(
      statesController: _states,
      onPressed: widget.onPressed,
      trailingIcon: widget.trailing,
      closeOnActivate: widget.closeOnActivate,
      child: widget.child,
    ),
  );
}
