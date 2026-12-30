import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final _claude = Agent(id: "claude", name: "Claude", available: true);

extension TabAgent on Tab {
  /// Who has its conversation now, by the id that deskd takes.
  Agent get agent => kind == TabKind.TAB_KIND_AGENT
      ? Agent(id: agentId, name: agentName, available: true)
      : _claude;
}

extension AgentNamed on IList<Agent> {
  Agent named(String id) => firstWhere(
    (each) => each.id == id,
    orElse: () => Agent(id: id, name: id),
  );
}

extension AgentsHere on WorkspaceSnapshot {
  /// Who could have the conversation of [tab]: Claude, the machine's other
  /// agents, and in any case the one that has it.
  IList<Agent> agentsFor(Tab tab) => [
    _claude,
    ...agents.where((each) => each.available || each.id == tab.agentId),
  ].lock;
}
