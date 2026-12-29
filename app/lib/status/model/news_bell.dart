import "dart:async";
import "dart:io";

import "package:desk/app/headless.dart";
import "package:desk/phone/model/phone_notices.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";

/// The system's notifications for news of Claude Code. Shown also while desk
/// is in front, since the owner is to see it for certain.
class NewsBell {
  const NewsBell();

  void ring(String id, {required String title, required String body}) {
    if (Platform.isAndroid) {
      PhoneNotices.instance.tell(_number(id), title: title, body: body);
    } else if (!Platform.environment.headless) {
      unawaited(_onMac(_number(id), title, body));
    }
  }

  /// The numbers of its notifications begin here.
  static const numbers = 0x40000000;

  /// It was dismissed, or is over.
  void hush(String id) {
    if (Platform.isAndroid || !Platform.environment.headless) {
      unawaited(FlutterLocalNotificationsPlugin().cancel(id: _number(id)));
    }
  }

  static Future<void> _onMac(int number, String title, String body) async {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
    await plugin.show(id: number, title: title, body: body);
  }

  /// The same for the same news after a new start, and none that the tabs'
  /// notifications count up to.
  static int _number(String id) =>
      numbers |
      id.codeUnits.fold(7, (sum, unit) => (sum * 31 + unit) & 0x3fffffff);
}
