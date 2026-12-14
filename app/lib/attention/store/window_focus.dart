import "package:caffeine/caffeine.dart";
import "package:material_ui/material_ui.dart";

final focusChanged = Event<bool>(debugLabel: "focusChanged");

final windowFocused = Store<bool>.accum((ctx) {
  final listener = AppLifecycleListener(
    onStateChange: (state) =>
        focusChanged(ctx, state == AppLifecycleState.resumed),
  );
  ctx
    ..on(focusChanged, (focused) async* {
      if (focused != ctx.current) {
        yield focused;
      }
    })
    ..on(ctx.dispose, (_) async* {
      listener.dispose();
    });
  return WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
}, debugLabel: "windowFocused");
