import "package:caffeine/caffeine.dart";
import "package:material_ui/material_ui.dart";

final focusChanged = Event<bool>();

final windowFocused = Store<bool>.accum((ctx) {
  final listener = AppLifecycleListener(
    onStateChange: (state) =>
        focusChanged(ctx, state == AppLifecycleState.resumed),
  );
  ctx
    ..on(focusChanged).parallel((focused) async* {
      if (focused != ctx.current) {
        yield (_) => focused;
      }
    })
    ..on(ctx.dispose).run((_) => listener.dispose());
  return WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
});
