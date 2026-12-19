import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/claude/widget/composer_box.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

class _Listening extends StatelessWidget {
  const _Listening({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    context.state(composing, listen: false);
    return child;
  }
}

void main() {
  testWidgets("a file dropped anywhere on a tab, far from its field, goes to "
      "that tab's composer", (tester) async {
    final drops = <(String, IList<String>)>[];
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            composing.overrideWith(
              Store.accum((ctx) {
                ctx.on(dropped, (drop) async* {
                  drops.add(drop);
                });
                return false;
              }),
            ),
          },
        ),
        child: const MaterialApp(
          home: _Listening(
            child: ImageDrop(tab: "a", child: SizedBox.expand()),
          ),
        ),
      ),
    );
    Future<void> platform(String method, Object arguments) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          "desktop_drop",
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, arguments),
          ),
          (_) {},
        );
    await platform("entered", [20.0, 20.0]);
    await platform("performOperation", ["/tmp/shot.png"]);
    await tester.pump();
    expect(drops, [
      ("a", IList(const ["/tmp/shot.png"])),
    ]);
  });
}
