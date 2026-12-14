import "package:material_ui/material_ui.dart";

enum Motion {
  press(Duration(milliseconds: 90)),
  hover(Duration(milliseconds: 120)),
  count(Duration(milliseconds: 150)),
  wheel(Duration(milliseconds: 150)),
  fold(Duration(milliseconds: 180)),
  frame(Duration(milliseconds: 120)),
  shimmer(Duration(milliseconds: 2000));

  const Motion(this.duration);

  final Duration duration;

  static const curve = Curves.easeOutCubic;
  static const pressedScale = 0.97;
}
