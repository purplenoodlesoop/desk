import "package:material_ui/material_ui.dart";

extension Ring on Color {
  List<BoxShadow> ring([double width = 1]) => [
    BoxShadow(color: this, spreadRadius: width),
  ];

  BoxDecoration inset(double radius, [double width = 1]) => BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: this, width: width),
  );
}
