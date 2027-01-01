import "dart:async";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/update/model/presence.dart";
import "package:desk/update/store/updating.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:molt/molt.dart";

const _away = Presence(
  active: true,
  fullScreen: false,
  dragging: false,
  listening: false,
  sinceKey: Duration(hours: 1),
);

class _Mac {
  _Mac() : now = _away, idle = 3600, installs = 0 {
    const channel = MethodChannel("molt");
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(
            channel,
            (call) async => switch (call.method) {
              "idle" => idle,
              "install" => ++installs > 0,
              _ => throw MissingPluginException(),
            },
          );
    final composer = Composer(field: field, focus: FocusNode());
    final elsewhere = Scope(
      overrides: {
        composers.overrideWith(Store.accum((_) => {"tab": composer}.lock)),
      },
    );
    scope = Scope(
      overrides: {
        composers.overrideWith(Store.accum((_) => const IMapConst({}))),
        machines.overrideWith(
          Store.accum(
            (_) => IListConst([
              const Machine.local(),
              Machine.remote(name: "server", scope: elsewhere),
            ]),
          ),
        ),
        update.overrideWith(Store.accum((_) => const Update.current())),
        presence.overrideWith(
          Store.accum(
            (_) =>
                () async => now,
          ),
        ),
        presenceChanges.overrideWith(
          Store.accum(
            (_) =>
                () => changes.stream,
          ),
        ),
        ...onAMac,
      },
    )..read(tapped);
    addTearDown(() {
      unawaited(changes.close());
      messenger.setMockMethodCallHandler(channel, null);
      scope.dispose();
      elsewhere.dispose();
      composer.dispose();
    });
  }

  final field = TextEditingController();
  final changes = StreamController<void>.broadcast();
  late final Scope scope;
  Presence? now;
  double idle;
  int installs;

  Future<bool> get unattended => scope.read(updateInstaller).unattended();

  Future<bool> install() =>
      scope.read(updateInstaller).install(Uint8List(0), File("release"));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final reasons = <String, void Function(_Mac)>{
    "somebody was at the Mac": (mac) => mac.idle = 599,
    "something is dragged": (mac) => mac.now = _away.copyWith(dragging: true),
    "somebody dictates": (mac) => mac.now = _away.copyWith(listening: true),
    "somebody types": (mac) =>
        mac.now = _away.copyWith(sinceKey: const Duration(seconds: 1)),
    "it would take the screen from another app": (mac) =>
        mac.now = _away.copyWith(active: false, fullScreen: true),
    "a message on another machine is not sent": (mac) => mac.field.text = "and",
    "nothing says what the owner does": (mac) => mac.now = null,
  };

  for (final MapEntry(key: why, value: happens) in reasons.entries) {
    test("desk is not replaced unasked when $why, not even with the release "
        "already here", () async {
      final mac = _Mac();
      expect(await mac.unattended, isTrue);
      happens(mac);
      expect(await mac.unattended, isFalse);
      expect(await mac.install(), isFalse);
      expect(mac.installs, 0);
    });
  }

  testWidgets("after a tap desk waits for a drag to end, and a message that "
      "is not sent, which deskd keeps, does not hold it", (tester) async {
    final mac = _Mac()
      ..idle = 0
      ..field.text = "and"
      ..now = _away.copyWith(dragging: true);
    updateTapped(mac.scope);
    await tester.pump();
    mac.scope.read(relaunchWait);
    final installed = mac.install();
    await tester.pump(const Duration(seconds: 5));
    expect(mac.installs, 0);
    expect(mac.scope.read(relaunchWait), contains("mouse"));
    mac
      ..now = _away.copyWith(sinceKey: const Duration(seconds: 1))
      ..changes.add(null);
    await tester.pump();
    expect(await installed, isTrue);
    expect(mac.scope.read(relaunchWait), isNull);
  });

  testWidgets("a manual relaunch works during a call and after a key press", (
    tester,
  ) async {
    final mac = _Mac()
      ..now = _away.copyWith(listening: true, sinceKey: Duration.zero);
    expect(await mac.install(), isFalse);
    updateTapped(mac.scope);
    await tester.pump();
    expect(await mac.install(), isTrue);
    expect(mac.installs, 1);
  });

  testWidgets("desk is free again as soon as the message is sent", (
    tester,
  ) async {
    final mac = _Mac();
    bool free() => mac.scope.read(updateFree);
    expect(free(), isTrue);
    mac.field.text = "and";
    await tester.pump();
    expect(free(), isFalse);
    mac.field.clear();
    await tester.pump();
    expect(free(), isTrue);
  });

  testWidgets("a name half typed holds desk back", (tester) async {
    final mac = _Mac();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final name = TextEditingController(text: "name");
    addTearDown(name.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: EditableText(
          controller: name,
          focusNode: focus,
          autofocus: true,
          style: const TextStyle(),
          cursorColor: const Color(0xFF000000),
          backgroundCursorColor: const Color(0xFF000000),
        ),
      ),
    );
    await tester.pump();
    expect(mac.scope.read(updateFree), isFalse);
    expect(await mac.unattended, isFalse);
    updateTapped(mac.scope);
    mac.scope.read(relaunchWait);
    await tester.pump();
    final install = mac.install();
    await tester.pump();
    expect(mac.installs, 0);
    expect(mac.scope.read(relaunchWait), contains("field"));
    focus.unfocus();
    await tester.pump();
    expect(await install, isTrue);
    expect(await mac.unattended, isTrue);
  });
}
