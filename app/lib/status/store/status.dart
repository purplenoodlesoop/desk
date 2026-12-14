import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/link/store/link.dart";

final status = Store<StatusSnapshot>.accum((ctx) {
  ctx.on(incoming, (event) async* {
    if (event.hasStatus()) {
      yield event.status;
    }
  });
  return StatusSnapshot();
}, debugLabel: "status");
