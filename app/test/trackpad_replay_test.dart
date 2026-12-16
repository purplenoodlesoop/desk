import "dart:convert";
import "dart:io";

import "package:desk/app/scroll/pan_resampling.dart";
import "package:flutter/gestures.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

class _Binding extends AutomatedTestWidgetsFlutterBinding with PanResampling {}

class _List extends StatelessWidget {
  const _List({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ListView.builder(
      controller: controller,
      itemCount: 4000,
      itemExtent: 40,
      itemBuilder: (context, index) => Text("row $index"),
    ),
  );
}

/// One recorded gesture: each event's macOS timestamp, when it reached desk,
/// and the cumulative vertical pan, all from the gesture's start.
typedef _Gesture = ({
  List<({Duration os, Duration arrived, double pan})> points,
  Duration endOs,
  Duration endArrived,
});

List<_Gesture> _recorded() {
  final json = jsonDecode(
    File("test/fixtures/trackpad_gestures.json").readAsStringSync(),
  ) as Map<String, Object?>;
  return [
    for (final gesture in json["gestures"]! as List<Object?>)
      if (gesture case {
        "points": final List<Object?> points,
        "end": [final num endOs, final num endArrived],
      })
        (
          points: [
            for (final point in points)
              if (point case [final num os, final num arrived, final num pan])
                (
                  os: Duration(microseconds: os.toInt()),
                  arrived: Duration(microseconds: arrived.toInt()),
                  pan: pan.toDouble(),
                ),
          ],
          endOs: Duration(microseconds: endOs.toInt()),
          endArrived: Duration(microseconds: endArrived.toInt()),
        ),
  ];
}

const _frame = Duration(microseconds: 8333);

/// Plays one gesture into a list at its recorded timing and returns how far
/// the list moved in each frame while the finger was down.
Future<List<double>> _play(WidgetTester tester, _Gesture gesture) async {
  final controller = ScrollController(initialScrollOffset: 80000);
  await tester.pumpWidget(_List(controller: controller));
  await tester.pump(const Duration(seconds: 5));
  final painted = <double>[];
  var recording = true;
  addTearDown(() => recording = false);
  tester.binding.addPersistentFrameCallback((_) {
    if (recording && controller.hasClients) {
      painted.add(controller.offset);
    }
  });
  final pointer = TestPointer(1, PointerDeviceKind.trackpad);
  const at = Offset(200, 300);
  var now = Duration.zero;
  var frameAt = _frame;
  Future<void> until(Duration time) async {
    while (frameAt <= time) {
      await tester.pump(frameAt - now);
      now = frameAt;
      frameAt += _frame;
    }
    await tester.binding.delayed(time - now);
    now = time;
  }

  await tester.sendEventToBinding(pointer.panZoomStart(at));
  final down = painted.length;
  for (final point in gesture.points) {
    await until(point.arrived);
    await tester.sendEventToBinding(
      pointer.panZoomUpdate(at, pan: Offset(0, point.pan), timeStamp: point.os),
    );
  }
  await until(gesture.endArrived);
  final up = painted.length;
  await tester.sendEventToBinding(pointer.panZoomEnd(timeStamp: gesture.endOs));
  await until(gesture.endArrived + const Duration(milliseconds: 300));
  return [for (var i = down + 1; i < up; i++) painted[i] - painted[i - 1]];
}

/// The share of moving frames that are out of line with their neighbours:
/// a step further than 40% from the mean of the steps either side. A finger
/// speeding up or slowing down stays in line; a stutter does not.
double _stutter(List<List<double>> drags) {
  var frames = 0;
  var out = 0;
  for (final steps in drags) {
    final first = steps.indexWhere((step) => step.abs() > 0.5);
    if (first < 0) {
      continue;
    }
    for (var i = first + 1; i < steps.length - 1; i++) {
      final (a, b, c) = (steps[i - 1], steps[i], steps[i + 1]);
      final scale = [a.abs(), b.abs(), c.abs()].reduce((x, y) => x > y ? x : y);
      if (scale < 3) {
        continue;
      }
      frames++;
      if ((b - (a + c) / 2).abs() > 0.4 * scale) {
        out++;
      }
    }
  }
  return frames == 0 ? 0 : out / frames;
}

void main() {
  _Binding();

  testWidgets(
    "the owner's recorded trackpad gestures move the list evenly per frame",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final drags = [
        for (final gesture in _recorded()) await _play(tester, gesture),
      ];
      // The resampler alone left 4.4% of these frames out of line.
      expect(_stutter(drags), lessThan(0.015));
    },
  );
}
