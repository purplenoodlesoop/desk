import "package:desk/link/store/desk.dart";

/// Calls of one lane go one after another, and never wait for another lane's:
/// a message is sent while a draft is still on its way.
enum Lane { orders, messages, drafts }

final class Call {
  const Call(this.what, this.run, {this.lane = Lane.orders, this.failed});

  final String what;
  final Future<Object?> Function(Desk desk) run;
  final Lane lane;

  /// Called when it did not go through.
  final void Function()? failed;
}
