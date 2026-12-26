import "package:caffeine/caffeine.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// A file on its way to the machine its tab runs on, and how much of it is
/// there.
typedef Sending = ({String name, double part});

/// (tab, file), the file null once it is there or could not be sent.
final sendingChanged = Event<(String, Sending?)>();

/// The file each tab is being sent, by tab.
final sending = Store<IMap<String, Sending>>.accum((ctx) {
  ctx.on(sendingChanged).parallel((change) async* {
    final (tab, file) = change;
    yield (now) => file == null ? now.remove(tab) : now.add(tab, file);
  });
  return const IMapConst({});
});
