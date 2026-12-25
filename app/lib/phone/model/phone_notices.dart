import "dart:async";

import "package:desk/phone/model/alert.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";

/// A notification the owner tapped: the tab it names, on its machine.
typedef Opened = ({String machine, String tab});

/// The phone's notifications: a quiet one that keeps the app running while
/// it watches the machines, and one for each tab that starts needing the
/// owner. One per app, since the plugin behind them is.
final class PhoneNotices {
  PhoneNotices._();

  static final instance = PhoneNotices._();

  static const _running = 1;
  static const _watching = AndroidNotificationDetails(
    "desk-running",
    "desk running",
    channelDescription: "Keeps desk connected to your machines.",
    importance: Importance.min,
    priority: Priority.min,
    ongoing: true,
    showWhen: false,
  );
  static const _needsYou = AndroidNotificationDetails(
    "desk-needs-you",
    "Needs you",
    channelDescription: "A session waits on your answer.",
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _claude = AndroidNotificationDetails(
    "desk-claude",
    "Claude Code",
    channelDescription: "Claude Code on a machine has changed.",
    importance: Importance.high,
    priority: Priority.high,
    styleInformation: BigTextStyleInformation(""),
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  final _opened = StreamController<Opened>.broadcast();
  var _next = _running;

  /// Taps on an alert, as the tab it opens.
  Stream<Opened> get opened => _opened.stream;

  /// Starts the notifications and the service that keeps desk running.
  Future<void> start() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings("@mipmap/ic_launcher"),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (_openedBy(response.payload) case final opened?) {
          _opened.add(opened);
        }
      },
    );
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await android?.startForegroundService(
      id: _running,
      title: "desk",
      body: "Connected to your machines",
      notificationDetails: _watching,
      foregroundServiceTypes: {
        AndroidServiceForegroundType.foregroundServiceTypeRemoteMessaging,
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.notificationResponse?.payload case final payload?) {
      if (_openedBy(payload) case final opened?) {
        _opened.add(opened);
      }
    }
  }

  void show(Alert alert) {
    _next += 1;
    unawaited(
      _plugin.show(
        id: _next,
        title: alert.title,
        body: alert.body,
        notificationDetails: const NotificationDetails(android: _needsYou),
        payload: "${alert.machine}\n${alert.tab}",
      ),
    );
  }

  /// News of a machine rather than of a tab: a tap opens desk.
  void tell(int id, {required String title, required String body}) => unawaited(
    _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _claude),
    ),
  );

  static Opened? _openedBy(String? payload) {
    final parts = (payload ?? "").split("\n");
    return parts.length == 2 && parts.every((part) => part.isNotEmpty)
        ? (machine: parts[0], tab: parts[1])
        : null;
  }
}
