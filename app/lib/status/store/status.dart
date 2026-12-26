import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/link/store/link.dart";

final status = Store<StatusSnapshot>.accum((ctx) {
  ctx.on(incoming).parallel((event) async* {
    if (event.hasStatus()) {
      yield (_) => event.status;
    }
  });
  return StatusSnapshot();
});
