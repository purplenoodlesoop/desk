import "package:caffeine/caffeine.dart";
import "package:desk/workspace/model/drop_spot.dart";

final dropMoved = Event<DropSpot>(debugLabel: "dropMoved");
final dropLeft = Event<String>(debugLabel: "dropLeft");

final dropSpot = Store<DropSpot?>.accum((ctx) {
  ctx
    ..on(dropMoved, (spot) async* {
      if (ctx.current != spot) {
        yield spot;
      }
    })
    ..on(dropLeft, (tab) async* {
      if (ctx.current?.tab == tab) {
        yield null;
      }
    });
  return null;
}, debugLabel: "dropSpot");
