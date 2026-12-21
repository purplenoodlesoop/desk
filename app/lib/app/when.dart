import "package:intl/intl.dart";
import "package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart";

extension When on DateTime {
  String get weekdayTime => DateFormat("EEE HH:mm").format(toLocal());

  String get clock => DateFormat("HH:mm:ss").format(toLocal());

  String sent(DateTime now) {
    final local = toLocal();
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(local.year, local.month, local.day)).inDays;
    return switch (days) {
      <= 0 => DateFormat("HH:mm").format(local),
      < 7 => DateFormat("EEE HH:mm").format(local),
      _ when local.year == now.year => DateFormat("d MMM, HH:mm").format(local),
      _ => DateFormat("d MMM y, HH:mm").format(local),
    };
  }

  String since(DateTime now) {
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(year, month, day)).inDays;
    return switch (days) {
      <= 0 => "today",
      1 => "yesterday",
      < 7 => "$days days ago",
      _ => DateFormat("d MMM").format(toLocal()),
    };
  }
}

extension Stamp on Timestamp {
  DateTime? get time => hasSeconds() ? toDateTime() : null;
}
