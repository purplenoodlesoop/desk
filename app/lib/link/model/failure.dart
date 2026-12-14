import "package:freezed_annotation/freezed_annotation.dart";
import "package:grpc/grpc.dart";

part "failure.freezed.dart";

@freezed
sealed class Failure with _$Failure implements Exception {
  const Failure._();

  const factory Failure.ended() = Ended;
  const factory Failure.grpc(GrpcError error) = Grpc;
  const factory Failure.other(String text) = Other;

  factory Failure.of(Object error) => switch (error) {
    final Failure failure => failure,
    final GrpcError grpc => Failure.grpc(grpc),
    _ => Failure.other(error.toString()),
  };

  String get plain => switch (this) {
    Ended() => "deskd closed the connection.",
    Grpc(:final error) => switch (error.code) {
      StatusCode.unavailable => "deskd is not running.",
      StatusCode.deadlineExceeded => "deskd did not answer in time.",
      StatusCode.unimplemented => "deskd is older than this app.",
      _ => error.message ?? "deskd refused the request.",
    },
    Other() => "Something went wrong talking to deskd.",
  };

  String get technical => switch (this) {
    Ended() => "event stream ended",
    Grpc(:final error) => "gRPC ${error.codeName}: ${error.message ?? ""}",
    Other(:final text) => text,
  };
}
