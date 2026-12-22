import "package:desk/update/model/presence.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("desk is replaced by itself only with nobody at the Mac, and never "
      "where opening it would take the screen from another app", () {
    for (final locked in [false, true]) {
      for (final minutes in [0, 9, 10, 60]) {
        for (final active in [false, true]) {
          for (final fullScreen in [false, true]) {
            final presence = Presence(
              idle: Duration(minutes: minutes),
              locked: locked,
              active: active,
              fullScreen: fullScreen,
            );
            expect(
              presence.unseen,
              (locked || minutes >= 10) && !(fullScreen && !active),
              reason: "$presence",
            );
          }
        }
      }
    }
  });
}
