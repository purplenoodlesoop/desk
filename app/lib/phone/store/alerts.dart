import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/phone/model/alert.dart";
import "package:desk/phone/model/phone_notices.dart";
import "package:desk/workspace/store/workspace.dart";

/// How an alert reaches the owner: the phone's notification, unless a test
/// says otherwise.
final alertShown = Store<void Function(Alert)>.accum(
  (_) => PhoneNotices.instance.show,
  debugLabel: "alertShown",
);

/// Watches this machine's workspace and alerts for each tab that starts
/// needing the owner. The first snapshot after the app starts is where it
/// begins, so what already waited when the phone connected stays quiet.
final needingAlerts = Store<WorkspaceSnapshot?>.accum((ctx) {
  ctx.on(deskWorkspace, (next) async* {
    final before = ctx.current;
    if (before != null) {
      final show = alertShown(ctx);
      newlyNeeding(remoteMachine(ctx) ?? "", before, next).forEach(show);
    }
    yield next;
  });
  final now = deskWorkspace(ctx);
  return now.projects.isEmpty ? null : now;
}, debugLabel: "needingAlerts");
