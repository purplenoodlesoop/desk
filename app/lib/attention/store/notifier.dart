import "dart:async";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/app/headless.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/gen/desk/v1/events.pb.dart" show EventKindNotify;
import "package:desk/link/store/link.dart";
import "package:desk/workspace/store/actions.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";

final notifier = Store<int>.accum((ctx) {
  final plugin = FlutterLocalNotificationsPlugin();
  unawaited(
    plugin.initialize(
      settings: const InitializationSettings(
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final tab = response.payload;
        if (tab != null && tab.isNotEmpty) {
          tabRevealed(ctx, tab);
        }
      },
    ),
  );
  ctx.on(incoming).parallel((event) async* {
    final kind = event.kind;
    if (kind is! EventKindNotify ||
        windowFocused(ctx) ||
        Platform.environment.headless) {
      return;
    }
    final id = ctx.current + 1;
    yield (_) => id;
    if (id == 1) {
      await plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true);
    }
    await plugin.show(
      id: id,
      title: kind.notify.title,
      body: kind.notify.body,
      payload: kind.notify.tabId,
    );
  });
  return 0;
});
