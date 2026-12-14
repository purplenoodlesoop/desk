import "dart:math";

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
      itemCount: 2000,
      itemExtent: 40,
      itemBuilder: (context, index) => Text("row $index"),
    ),
  );
}

typedef _Swiped = ({List<double> drag, List<double> glide, double released});

final class _Swipe {
  const _Swipe(this.tester, {required this.speed, required this.length});

  final WidgetTester tester;
  final double speed;
  final Duration length;

  static const frame = Duration(microseconds: 8333);
  static const _lift = Duration(milliseconds: 4);

  double get perFrame => speed * frame.inMicroseconds / 1e6;

  List<Duration> get _moves => [
    for (
      var (i, at) = (0, const Duration(milliseconds: 4));
      at < length;
      at += Duration(milliseconds: i.isEven ? 12 : 4), i++
    )
      at,
  ];

  Offset _pan(Duration at) =>
      Offset(0, -(speed * at.inMicroseconds / 1e6).roundToDouble());

  Future<_Swiped> run() async {
    final controller = ScrollController(initialScrollOffset: 2000);
    await tester.pumpWidget(_List(controller: controller));
    final painted = <({double pixels, bool gliding})>[];
    var recording = true;
    addTearDown(() => recording = false);
    tester.binding.addPersistentFrameCallback((_) {
      if (recording && controller.hasClients) {
        painted.add((
          pixels: controller.offset,
          gliding: controller.position.activity is BallisticScrollActivity,
        ));
      }
    });
    final pointer = TestPointer(1, PointerDeviceKind.trackpad);
    const at = Offset(200, 300);
    final moves = _moves;
    final lift = moves.last + _lift;
    var now = Duration.zero;
    var frameAt = frame;
    Future<void> until(Duration time) async {
      while (frameAt <= time) {
        await tester.pump(frameAt - now);
        now = frameAt;
        frameAt += frame;
      }
      await tester.binding.delayed(time - now);
      now = time;
    }

    await tester.sendEventToBinding(pointer.panZoomStart(at));
    for (final move in moves) {
      await until(move);
      await tester.sendEventToBinding(
        pointer.panZoomUpdate(at, pan: _pan(move), timeStamp: move),
      );
    }
    await until(lift);
    await tester.sendEventToBinding(pointer.panZoomEnd(timeStamp: lift));
    await until(lift + const Duration(seconds: 4));
    final released = painted.indexWhere((frame) => frame.gliding);
    final steps = [
      for (var i = 1; i < painted.length; i++)
        painted[i].pixels - painted[i - 1].pixels,
    ];
    return (
      drag: steps.sublist(0, released - 1),
      glide: steps.sublist(released - 1),
      released: painted[released - 1].pixels,
    );
  }
}

void main() {
  _Binding();

  testWidgets(
    "an unevenly timed trackpad swipe moves the list evenly per frame",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final swipe = _Swipe(
        tester,
        speed: 600,
        length: const Duration(milliseconds: 400),
      );
      final swiped = await swipe.run();
      final steady = swiped.drag.skip(6).toList();
      expect(
        steady,
        everyElement(closeTo(swipe.perFrame, 0.6)),
        reason: "$steady",
      );
    },
  );

  testWidgets(
    "a released swipe glides on at the finger's speed, as far as stock",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final swipe = _Swipe(
        tester,
        speed: 1500,
        length: const Duration(milliseconds: 250),
      );
      final swiped = await swipe.run();
      final around = [
        ...swiped.drag.skip(swiped.drag.length - 3),
        ...swiped.glide.take(3),
      ];
      expect(
        around,
        everyElement(closeTo(swipe.perFrame, swipe.perFrame * 0.2)),
        reason: "$around",
      );
      final glided = swiped.glide.fold<double>(0, (sum, step) => sum + step);
      final stock =
          const BouncingScrollPhysics(
            decelerationRate: ScrollDecelerationRate.fast,
          ).createBallisticSimulation(
            FixedScrollMetrics(
              minScrollExtent: 0,
              maxScrollExtent: 80000,
              pixels: swiped.released,
              viewportDimension: 600,
              axisDirection: AxisDirection.down,
              devicePixelRatio: 1,
            ),
            swipe.speed,
          )!;
      final expected = stock.x(10) - swiped.released;
      expect(glided, closeTo(expected, max(expected * 0.1, 4)));
    },
  );
}
