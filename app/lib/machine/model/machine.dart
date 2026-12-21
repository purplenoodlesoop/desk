import "package:caffeine/caffeine.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "machine.freezed.dart";

@freezed
sealed class Machine with _$Machine {
  const factory Machine.local() = Local;
  const factory Machine.remote({required String name, required Scope scope}) =
      Remote;

  const Machine._();

  static const thisMac = "This Mac";

  String get name => switch (this) {
    Local() => thisMac,
    Remote(:final name) => name,
  };
}
