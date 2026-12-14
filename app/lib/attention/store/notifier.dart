import "dart:async";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/app/headless.dart";
import "package:desk/attention/store/window_focus.dart";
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
          unawaited(tabRevealed(ctx, tab));
        }
      },
    ),
  );
  ctx.on(incoming, (event) async* {
    if (!event.hasNotify() ||
        windowFocused(ctx) ||
        Platform.environment.headless) {
      return;
    }
    final id = ctx.current + 1;
    yield id;
    if (id == 1) {
      await plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true);
    }
    await plugin.show(
      id: id,
      title: event.notify.title,
      body: event.notify.body,
      payload: event.notify.tabId,
    );
  });
  return 0;
}, debugLabel: "notifier");
