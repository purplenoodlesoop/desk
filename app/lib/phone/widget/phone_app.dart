import "dart:async";

import "package:desk/app/emoji.dart";
import "package:desk/app/family.dart";
import "package:desk/app/theme.dart";
import "package:desk/app/tone.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/phone/model/apple_emoji.dart";
import "package:desk/phone/model/folders.dart";
import "package:desk/phone/model/phone_notices.dart";
import "package:desk/phone/phone_router.dart";
import "package:desk/phone/phone_router.gr.dart";
import "package:desk/phone/store/alerts.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// desk on the phone: every machine remote over island, its tabs one at a
/// time, full screen.
class PhoneApp extends StatefulWidget {
  const PhoneApp({super.key});

  @override
  State<PhoneApp> createState() => _PhoneAppState();
}

class _PhoneAppState extends State<PhoneApp> {
  Brightness? _look;
  PhoneRouter? _router;
  StreamSubscription<Opened>? _opened;

  @override
  void initState() {
    super.initState();
    unawaited(PhoneNotices.instance.start());
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_emoji()));
    _opened = PhoneNotices.instance.opened.listen(
      (opened) => unawaited(
        _router?.push(PhoneTabRoute(machine: opened.machine, tab: opened.tab)),
      ),
    );
  }

  /// Fetches and loads the Mac's emoji in the background; text uses the
  /// system's until it is there.
  Future<void> _emoji() async {
    final addresses = Caffeine.of(context).read(machineAddresses).values;
    try {
      await AppleEmoji.start(await Folders.files, addresses);
    } on Exception {
      // No folder (tests) or no Mac: the system's emoji stay.
    }
  }

  @override
  void dispose() {
    unawaited(_opened?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A new look mounts every screen again, as on the Mac: colours are read
    // from Tone where they are used.
    final brightness = MediaQuery.platformBrightnessOf(context);
    Tone.brightness = brightness;
    if (brightness != _look || _router == null) {
      _look = brightness;
      _router = PhoneRouter();
    }
    return KeyedSubtree(
      key: ValueKey(brightness),
      child: MaterialApp.router(
        title: "desk",
        debugShowCheckedModeBanner: false,
        theme: brightness.desk,
        themeMode: ThemeMode.light,
        routerConfig: _router!.config(),
        builder: (context, child) => PhoneMachines(
          child: PhoneFrame(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}

/// The phone's machines where every widget below finds them, each watched
/// for tabs that start needing the owner.
class PhoneMachines extends StatelessWidget {
  const PhoneMachines({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final all = context.state(machines);
    for (final machine in all) {
      if (machine case Remote(:final scope)) {
        scope.read(needingAlerts);
      }
    }
    return MachineSet(
      app: Caffeine.of(context),
      machines: all,
      active: all.firstOrNull?.name ?? "",
      child: child,
    );
  }
}

/// Every phone screen's frame: the app's ground and text, and the keyboard
/// pushing the screen up. The Scaffold takes the inset the keyboard covers
/// off the bottom, so a focused field stays above it.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Tone.ground.color,
    resizeToAvoidBottomInset: true,
    body: Material(
      color: Tone.ground.color,
      textStyle: TextStyle(
        fontFamily: Family.inter.name,
        fontFamilyFallback: [Family.symbols.name, appleEmoji],
        fontSize: 14,
        color: Tone.text.color,
      ),
      child: child,
    ),
  );
}
