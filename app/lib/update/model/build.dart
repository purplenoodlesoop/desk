import "package:freezed_annotation/freezed_annotation.dart";

part "build.freezed.dart";

@freezed
abstract class Build with _$Build {
  const Build._();

  const factory Build({
    required String running,
    @Default("") String installed,
  }) = _Build;

  bool get newer => installed.isNotEmpty && installed != running;
}
