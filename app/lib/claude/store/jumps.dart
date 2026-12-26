import "package:caffeine/caffeine.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// The owner chose a found message: its tab shows it once the conversation
/// is there. (tab, item)
final jumpWanted = Event<(String, String)>();

/// The tab has shown the message it was asked to.
final jumpDone = Event<String>();

/// The message each tab is still to show, by tab.
final jumps = Store<IMap<String, String>>.accum((ctx) {
  ctx
    ..on(jumpWanted).set((wanted) => ctx.current.add(wanted.$1, wanted.$2))
    ..on(jumpDone).set((tab) => ctx.current.remove(tab));
  return const IMapConst({});
});
