import "package:desk/link/store/desk.dart";

final class Call {
  const Call(this.what, this.run);

  final String what;
  final Future<Object?> Function(Desk desk) run;
}
