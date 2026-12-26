import "dart:typed_data";
import "dart:ui" as ui;

import "package:caffeine/caffeine.dart";
import "package:desk/claude/widget/attachments.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
import "package:desk/image/store/image_reader.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

const source = Size(2400, 1600);

Future<Uint8List> png() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
      .drawRect(Offset.zero & source, Paint()..color = const Color(0xFF8040C0));
  final image = await recorder.endRecording().toImage(
    source.width.toInt(),
    source.height.toInt(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

extension on WidgetTester {
  Future<IList<ui.Image>> decoded() async {
    await runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await pump();
    return widgetList<RawImage>(find.byType(RawImage))
        .map((raw) => raw.image)
        .nonNulls
        .toIList();
  }
}

void main() {
  testWidgets(
    "a sent image shows in the owner's message, decoded at thumbnail size",
    (tester) async {
      final bytes = (await tester.runAsync(png))!;
      final read = <String>[];
      await tester.pumpWidget(
        Caffeine(
          scopeFactory: (_) => Scope(
            overrides: {
              imageReader.overrideWith(
                Store.accum(
                  (_) => (key) async {
                    read.add(key);
                    return bytes;
                  },
                ),
              ),
            },
          ),
          child: MaterialApp(
            home: Material(
              child: UserMessage(
                text: "See the screenshot",
                item: pb.Item(
                  id: "u",
                  content: const .userText("See the screenshot"),
                  userImageKeys: ["k"],
                ),
              ),
            ),
          ),
        ),
      );
      final shown = await tester.decoded();

      expect(read, ["k"]);
      expect(shown, hasLength(1));
      expect(shown.single.width, lessThan(source.width / 2));
    },
  );

  testWidgets(
    "composer thumbnails stay decoded across state echoes, read once",
    (tester) async {
      final bytes = (await tester.runAsync(png))!;
      final read = <String>[];
      final echoed = ValueNotifier(
        IList([pb.Image(mediaType: "image/png", key: "k")]),
      );
      await tester.pumpWidget(
        Caffeine(
          scopeFactory: (_) => Scope(
            overrides: {
              imageReader.overrideWith(
                Store.accum(
                  (_) => (key) async {
                    read.add(key);
                    return bytes;
                  },
                ),
              ),
            },
          ),
          child: MaterialApp(
            home: Material(
              child: ValueListenableBuilder(
                valueListenable: echoed,
                builder: (_, images, _) =>
                    Attachments(tab: "t", images: images),
              ),
            ),
          ),
        ),
      );
      final before = await tester.decoded();

      for (var echo = 1; echo <= 5; echo++) {
        echoed.value = IList([pb.Image(mediaType: "image/png", key: "k")]);
        await tester.pump();
        final during = tester
            .widgetList<RawImage>(find.byType(RawImage))
            .map((raw) => raw.image)
            .toList();
        expect(during, hasLength(1));
        expect(during.single?.isCloneOf(before.single), isTrue);
      }
      expect(read, ["k"]);
      expect(before.single.width, lessThan(source.width / 2));
    },
  );
}
