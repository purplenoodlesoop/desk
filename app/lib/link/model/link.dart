import "package:freezed_annotation/freezed_annotation.dart";

part "link.freezed.dart";

@freezed
sealed class Link with _$Link {
  const factory Link.connecting() = Connecting;
  const factory Link.up() = Up;
  const factory Link.down({
    required String reason,
    required String detail,
    required DateTime retryAt,
    required DateTime since,
  }) = Down;
}
