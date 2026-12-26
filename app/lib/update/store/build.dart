import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/update/model/build.dart";
import "package:desk/update/model/bundle.dart";
import "package:desk/update/model/presence.dart";

final buildChecked = Event<void>();
final relaunched = Event<void>();

final installedBuild = Store<Build>.accum((ctx) {
  final bundle = Bundle.current();
  ctx
    ..on(buildChecked).restart((_) async* {
      final installed = await bundle.version();
      if (installed.isNotEmpty && installed != ctx.current.installed) {
        yield (state) => state.copyWith(installed: installed);
      }
      if (ctx.current.newer) {
        final presence = await Presence.now();
        if (presence != null && presence.unseen) {
          await bundle.relaunch(presence);
        }
      }
      await Future<void>.delayed(Bundle.every);
      buildChecked(ctx);
    })
    ..on(relaunched).drop((_) async* {
      await bundle.relaunch(await Presence.now());
    });
  buildChecked(ctx);
  return Build(running: bundle.versionNow());
});
