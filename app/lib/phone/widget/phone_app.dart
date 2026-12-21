import "dart:async";

import "package:desk/app/family.dart";
import "package:desk/app/theme.dart";
import "package:desk/app/tone.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/widget/machine_set.dart";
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
    _opened = PhoneNotices.instance.opened.listen(
      (opened) => unawaited(
        _router?.push(PhoneTabRoute(machine: opened.machine, tab: opened.tab)),
      ),
    );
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
          child: Material(
            color: Tone.ground.color,
            textStyle: TextStyle(
              fontFamily: Family.inter.name,
              fontFamilyFallback: [Family.symbols.name],
              fontSize: 14,
              color: Tone.text.color,
            ),
            child: child,
          ),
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
