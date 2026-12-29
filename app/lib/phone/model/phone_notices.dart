import "dart:async";

import "package:desk/phone/model/alert.dart";
import "package:desk/status/model/news_bell.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";

/// A notification the owner tapped: the tab it names, on its machine.
typedef Opened = ({String machine, String tab});

/// A notification as it stands in the phone's list.
typedef Notice = ({int id, String title, String body});

/// The phone's notifications: one for each tab that starts needing the owner,
/// and those about Claude Code. The service that watches the machines shows
/// them, and the window hears of the taps. One for each, since the plugin
/// behind them is.
final class PhoneNotices {
  PhoneNotices._();

  static final instance = PhoneNotices._();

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

  static const _needsYouStill = AndroidNotificationDetails(
    "desk-needs-you",
    "Needs you",
    importance: Importance.high,
    priority: Priority.high,
    silent: true,
  );

  static const _claudeStill = AndroidNotificationDetails(
    "desk-claude",
    "Claude Code",
    importance: Importance.high,
    priority: Priority.high,
    styleInformation: BigTextStyleInformation(""),
    silent: true,
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  final _opened = StreamController<Opened>.broadcast();

  /// Taps on an alert, as the tab it opens.
  Stream<Opened> get opened => _opened.stream;

  /// Before the first is shown.
  Future<void> ready() => _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings("@mipmap/ic_launcher"),
    ),
    onDidReceiveNotificationResponse: (response) => _open(response.payload),
  );

  /// In the window: asks for leave to notify, and hears of the taps, the one
  /// that opened desk included.
  Future<void> attend() async {
    await ready();
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    final launch = await _plugin.getNotificationAppLaunchDetails();
    _open(launch?.notificationResponse?.payload);
  }

  /// A tab that needs the owner again takes the place of its last alert.
  Future<void> show(Alert alert) {
    final payload = "${alert.machine}\n${alert.tab}";
    return _plugin.show(
      id: _number(payload),
      title: alert.title,
      body: alert.body,
      notificationDetails: const NotificationDetails(android: _needsYou),
      payload: payload,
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

  /// Those the owner has neither opened nor dismissed.
  Future<IList<Notice>> standing() async => [
    for (final one in await _plugin.getActiveNotifications())
      if (one
          case ActiveNotification(
            :final id?,
            :final title?,
            :final body?,
            :final channelId,
          )
          when channelId == _needsYou.channelId ||
              channelId == _claude.channelId)
        (id: id, title: title, body: one.bigText ?? body),
  ].lock;

  /// Shows [notices] once more without a sound, since the owner has heard of
  /// them. That of a tab which is not among [waiting] any more is left out.
  Future<void> showAgain(
    IList<Notice> notices, {
    required Iterable<Opened> waiting,
  }) async {
    final payloads = {
      for (final (:machine, :tab) in waiting)
        _number("$machine\n$tab"): "$machine\n$tab",
    };
    for (final (:id, :title, :body) in notices) {
      final payload = payloads[id];
      final isOfTab = id & NewsBell.numbers == 0;
      if (isOfTab && payload == null) {
        continue;
      }
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: isOfTab ? _needsYouStill : _claudeStill,
        ),
        payload: payload,
      );
    }
  }

  void _open(String? payload) {
    final parts = (payload ?? "").split("\n");
    if (parts.length == 2 && parts.every((part) => part.isNotEmpty)) {
      _opened.add((machine: parts[0], tab: parts[1]));
    }
  }

  /// The same for a tab after a new start, and none of the service's own or of
  /// the news about Claude Code.
  static int _number(String payload) =>
      0x20000000 |
      payload.codeUnits.fold(7, (sum, unit) => (sum * 31 + unit) & 0x1fffffff);
}
