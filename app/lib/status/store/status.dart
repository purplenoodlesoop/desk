import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/events.pb.dart" show EventKindStatus;
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/link/store/link.dart";

final status = Store<StatusSnapshot>.accum((ctx) {
  ctx.on(incoming).parallel((event) async* {
    if (event.kind case EventKindStatus(:final status)) {
      yield (_) => status;
    }
  });
  return StatusSnapshot();
});
