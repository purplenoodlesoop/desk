import "package:desk/link/model/failure.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "fault.freezed.dart";

@freezed
abstract class Fault with _$Fault {
  const factory Fault({required String what, required Failure failure}) =
      _Fault;

  static const Fault? none = null;
}
