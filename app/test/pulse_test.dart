import "package:desk/claude/model/pulse.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("elapsed and tokens read as Claude Code writes them", () {
    expect([12, 64, 3720].map((s) => Duration(seconds: s).elapsed), [
      "12s",
      "1m 04s",
      "1h 02m",
    ]);
    expect([345, 1234, 98765, 123456].map((n) => n.tokens), [
      "345",
      "1.2k",
      "98.8k",
      "123k",
    ]);
  });

  test("the spinner runs forward then back, one frame per step", () {
    final frames = [
      for (var step = 0; step < 20; step++)
        Spinner.frameAt(Duration(milliseconds: step * 120)),
    ];
    expect(frames.take(10).join(), "·✢✳✶✻✽✻✶✳✢");
    expect(frames.skip(10).join(), frames.take(10).join());
  });
}
