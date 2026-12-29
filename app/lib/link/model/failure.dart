import "package:freezed_annotation/freezed_annotation.dart";
import "package:grpc/grpc.dart";

part "failure.freezed.dart";

@freezed
sealed class Failure with _$Failure implements Exception {
  const Failure._();

  const factory Failure.ended() = Ended;
  const factory Failure.grpc(GrpcError error) = Grpc;
  const factory Failure.other(String text) = Other;

  /// What desk itself refuses, in the words the owner reads.
  const factory Failure.said(String text) = Said;

  factory Failure.of(Object error) => switch (error) {
    final Failure failure => failure,
    final GrpcError grpc => Failure.grpc(grpc),
    _ => Failure.other(error.toString()),
  };

  /// deskd was not told the fingerprint of this device's key.
  static const stranger = "This device is not let in yet.";

  String get plain => switch (this) {
    Ended() => "deskd closed the connection.",
    Grpc(:final error) => switch (error.code) {
      StatusCode.unavailable => "deskd is not running.",
      StatusCode.deadlineExceeded => "deskd did not answer in time.",
      StatusCode.unimplemented => "deskd is older than this app.",
      StatusCode.unauthenticated => stranger,
      _ when dropped => "deskd closed the connection.",
      _ => error.message ?? "deskd refused the request.",
    },
    Other() => "Something went wrong talking to deskd.",
    Said(:final text) => text,
  };

  /// The connection itself went away (deskd restarting, the network
  /// blinking), as opposed to deskd answering with an error.
  bool get dropped => switch (this) {
    Ended() => true,
    Grpc(:final error) =>
      error.code == StatusCode.unavailable ||
          _transport.hasMatch(error.message ?? ""),
    Other(:final text) => _transport.hasMatch(text),
    Said() => false,
  };

  /// What the owner reads while the link is down: a fresh drop is a
  /// reconnect in progress, said so for its first [_patience]; after that,
  /// what went wrong.
  String reasonAfter(Duration down) =>
      dropped && down < _patience ? "Reconnecting to deskd…" : plain;

  String get technical => switch (this) {
    Ended() => "event stream ended",
    Grpc(:final error) => "gRPC ${error.codeName}: ${error.message ?? ""}",
    Other(:final text) || Said(:final text) => text,
  };
}

const _patience = Duration(seconds: 30);

final _transport = RegExp(
  "terminat|connection (closed|reset|refused)|goaway|socket|broken pipe",
  caseSensitive: false,
);
