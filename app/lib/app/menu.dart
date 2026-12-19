import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// A menu opened or closed; its controller says which.
final menuToggled = Event<MenuController>(debugLabel: "menuToggled");

/// A menu anchor that tells when it opens and closes, so what it belongs to
/// can stay while it is open.
class Menu extends StatefulWidget {
  const Menu({
    required this.entries,
    required this.builder,
    this.offset = Offset.zero,
    this.style,
    super.key,
  });

  final List<Widget> entries;
  final MenuAnchorChildBuilder builder;
  final Offset offset;
  final MenuStyle? style;

  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> {
  final _controller = MenuController();

  void _toggled() => unawaited(context.fire(menuToggled, _controller));

  @override
  Widget build(BuildContext context) => MenuAnchor(
    controller: _controller,
    alignmentOffset: widget.offset,
    style: widget.style,
    menuChildren: widget.entries,
    onOpen: _toggled,
    onClose: _toggled,
    builder: widget.builder,
  );
}
