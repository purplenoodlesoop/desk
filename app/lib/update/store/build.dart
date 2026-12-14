import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/update/model/build.dart";
import "package:desk/update/model/bundle.dart";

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
      await Future<void>.delayed(Bundle.every);
      unawaited(buildChecked(ctx));
    }, concurrency: Concurrency.restart)
    ..on(relaunched, (_) async* {
      await bundle.relaunch();
    }, concurrency: Concurrency.drop);
  unawaited(buildChecked(ctx));
  return Build(running: bundle.versionNow());
}, debugLabel: "installedBuild");
