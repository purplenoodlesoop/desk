import "package:freezed_annotation/freezed_annotation.dart";

part "drop_spot.freezed.dart";

enum Spot {
  before,
  onto,
  after;

  static Spot at(double y, double height) => y < height * 0.3
      ? Spot.before
      : (y > height * 0.7 ? Spot.after : Spot.onto);
}

@freezed
abstract class DropSpot with _$DropSpot {
  const factory DropSpot(String tab, Spot spot) = _DropSpot;
}
