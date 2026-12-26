import "package:caffeine/caffeine.dart";
import "package:desk/workspace/model/drop_spot.dart";

final dropMoved = Event<DropSpot>();
final dropLeft = Event<String>();

final dropSpot = Store<DropSpot?>.accum((ctx) {
  ctx
    ..on(dropMoved).parallel((spot) async* {
      if (ctx.current != spot) {
        yield (_) => spot;
      }
    })
    ..on(dropLeft).parallel((tab) async* {
      if (ctx.current?.tab == tab) {
        yield (_) => null;
      }
    });
  return null;
});
