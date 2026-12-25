import "package:caffeine/caffeine.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// A file on its way to the machine its tab runs on, and how much of it is
/// there.
typedef Sending = ({String name, double part});

/// (tab, file), the file null once it is there or could not be sent.
final sendingChanged = Event<(String, Sending?)>(debugLabel: "sendingChanged");

/// The file each tab is being sent, by tab.
final sending = Store<IMap<String, Sending>>.accum((ctx) {
  ctx.on(sendingChanged, (change) async* {
    final (tab, file) = change;
    yield file == null ? ctx.current.remove(tab) : ctx.current.add(tab, file);
  });
  return const IMapConst({});
}, debugLabel: "sending");
