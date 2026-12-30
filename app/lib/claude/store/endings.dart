import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// deskd was asked to give a tab to another agent, and said what would end.
final endingTold = Event<(SetAgentRequest, IList<String>)>();

/// The owner left it at that, or opened the popup anew. (tab)
final endingDropped = Event<String>();

/// The agent each tab was to go to when something that still runs would end
/// with that, and what would: the owner is asked once more. By tab.
final endings = Store<IMap<String, (String, IList<String>)>>.accum((ctx) {
  ctx
    ..on(endingTold).set((told) {
      final (request, runs) = told;
      return runs.isEmpty
          ? ctx.current.remove(request.tabId)
          : ctx.current.add(request.tabId, (request.agentId, runs));
    })
    ..on(endingDropped).set((tab) => ctx.current.remove(tab));
  return const IMapConst({});
});
