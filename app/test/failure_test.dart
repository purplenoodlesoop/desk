import "package:desk/link/model/failure.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";

void main() {
  test("a dropped connection reads as reconnecting for its first 30 s, then "
      "as what went wrong; an answer from deskd is never a reconnect", () {
    final drops = [
      const Failure.ended(),
      const Failure.grpc(
        GrpcError.unknown("Connection is being forcefully terminated"),
      ),
      const Failure.grpc(GrpcError.unavailable("Connection refused")),
    ];
    for (final failure in drops) {
      expect(failure.dropped, isTrue);
      expect(
        failure.reasonAfter(const Duration(seconds: 5)),
        "Reconnecting to deskd…",
      );
      expect(failure.reasonAfter(const Duration(seconds: 31)), failure.plain);
      expect(failure.plain, isNot(contains("forcefully")));
    }
    const answered = Failure.grpc(GrpcError.permissionDenied("no"));
    expect(answered.dropped, isFalse);
    expect(answered.reasonAfter(Duration.zero), "no");
  });
}
