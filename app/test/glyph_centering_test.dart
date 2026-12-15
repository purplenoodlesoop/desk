import "dart:io";

import "package:desk/app/symbol_glyph.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

class _Ink {
  const _Ink(this.top, this.bottom);

  final double top;
  final double bottom;

  double get middle => (top + bottom) / 2;
}

class _Probe {
  const _Probe(this.tester);

  final WidgetTester tester;

  static const ratio = 4.0;

  Future<void> fonts() async {
    for (final (family, files) in [
      ("Inter", ["Inter-Regular.ttf"]),
      ("Noto Sans Symbols 2", ["NotoSansSymbols2-Regular.otf"]),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        final bytes = File("assets/fonts/$file").readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  }

  Future<(_Ink, _Ink)> measure(Widget mark) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    mark,
                    const Text(
                      "desk",
                      style: TextStyle(
                        fontFamily: "Inter",
                        fontSize: 12.5,
                        color: Color(0xFF000000),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: ratio);
      final data = await image.toByteData();
      return (image.width, image.height, data!);
    });
    final (width, height, data) = bytes!;
    _Ink scan(bool Function(int r, int g, int b) hit) {
      var top = height;
      var bottom = -1;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final i = (y * width + x) * 4;
          if (hit(
            data.getUint8(i),
            data.getUint8(i + 1),
            data.getUint8(i + 2),
          )) {
            top = y < top ? y : top;
            bottom = y > bottom ? y : bottom;
          }
        }
      }
      return _Ink(top / ratio, (bottom + 1) / ratio);
    }

    return (
      scan((r, g, b) => r > 160 && g < 120 && b < 120),
      scan((r, g, b) => r < 90 && g < 90 && b < 90),
    );
  }
}

void main() {
  testWidgets("symbol marks sit centred on their label", (tester) async {
    final probe = _Probe(tester);
    await probe.fonts();
    for (final char in ["·", "✢", "✳", "✶", "✻", "✽", "◆"]) {
      final (mark, label) = await probe.measure(
        SymbolGlyph(char, color: const Color(0xFFFF0000)),
      );
      expect(
        (mark.middle - label.middle).abs(),
        lessThanOrEqualTo(0.5),
        reason: "$char is off by ${mark.middle - label.middle}",
      );
    }
  });
}
