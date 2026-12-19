import "package:desk/claude/widget/items.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("a finished turn says how long it worked, in the two largest units", () {
    expect(worked(const Duration(milliseconds: 400)), "Worked 1s");
    expect(worked(const Duration(seconds: 42)), "Worked 42s");
    expect(worked(const Duration(minutes: 3, seconds: 12)), "Worked 3m 12s");
    expect(
      worked(const Duration(hours: 1, minutes: 4, seconds: 9)),
      "Worked 1h 4m",
    );
  });
}
