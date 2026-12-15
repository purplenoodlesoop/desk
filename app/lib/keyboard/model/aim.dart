import "package:freezed_annotation/freezed_annotation.dart";

part "aim.freezed.dart";

@freezed
sealed class Aim with _$Aim {
  const factory Aim.focused() = AtFocus;
  const factory Aim.tab(String tab) = AtTab;
  const factory Aim.card(String project) = AtCard;
  const factory Aim.project(String project) = AtProject;
}
