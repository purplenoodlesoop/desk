import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/update/model/build.dart";
import "package:desk/update/model/bundle.dart";
import "package:desk/update/model/presence.dart";

final buildChecked = Event<void>(debugLabel: "buildChecked");
final relaunched = Event<void>(debugLabel: "relaunched");

final installedBuild = Store<Build>.accum((ctx) {
  final bundle = Bundle.current();
  ctx
    ..on(buildChecked, (_) async* {
      final installed = await bundle.version();
      if (installed.isNotEmpty && installed != ctx.current.installed) {
        yield ctx.current.copyWith(installed: installed);
      }
      if (ctx.current.newer) {
        final presence = await Presence.now();
        if (presence != null && presence.unseen) {
          await bundle.relaunch(presence);
        }
      }
      await Future<void>.delayed(Bundle.every);
      unawaited(buildChecked(ctx));
    }, concurrency: Concurrency.restart)
    ..on(relaunched, (_) async* {
      await bundle.relaunch(await Presence.now());
    }, concurrency: Concurrency.drop);
  unawaited(buildChecked(ctx));
  return Build(running: bundle.versionNow());
}, debugLabel: "installedBuild");
