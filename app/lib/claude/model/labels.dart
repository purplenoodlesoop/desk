import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

enum Mode {
  ask("default", "ask"),
  edits("acceptEdits", "edits"),
  plan("plan", "plan"),
  auto("auto", "auto"),
  bypass("bypassPermissions", "bypass");

  const Mode(this.value, this.label);

  final String value;
  final String label;

  /// What the owner puts a tab on: Claude's on any, another agent's on asking
  /// or on a model that reads each action first, and a program's on nothing.
  static List<Mode> of(String agent, String mode) => agent == "claude"
      ? values
      : mode == bypass.value
      ? const []
      : const [ask, auto];
}

extension ModeLabel on String {
  String get modeLabel =>
      Mode.values.where((mode) => mode.value == this).firstOrNull?.label ??
      this;
}

extension StateLabels on ClaudeTabState {
  /// The settings that the next message goes out with: those of the agent that
  /// waits to go on, if one does.
  ClaudeTabState get ahead => nextAgent.isEmpty
      ? this
      : ClaudeTabState(
          model: nextSettings.model,
          effort: nextSettings.effort,
          permissionMode: nextSettings.permissionMode,
        );

  /// The listed model this tab runs: an exact match, else the listed value
  /// the running model's full name contains (`opus` in `claude-opus-5-5`).
  Model? currentModel(IList<Model> models) =>
      models.where((m) => m.value == model).firstOrNull ??
      models
          .where((m) => m.value.isNotEmpty && model.contains(m.value))
          .firstOrNull;

  /// The efforts to choose from. Before it runs, Codex tells them for its usual
  /// model alone and takes them for its others: those are the [usual] ones.
  List<String> efforts(IList<Model> models, {bool usual = false}) =>
      [?currentModel(models), if (usual) ...models]
          .map((model) => model.efforts)
          .where((efforts) => efforts.isNotEmpty)
          .firstOrNull ??
      const [];

  String modelLabel(IList<Model> models) {
    final known = currentModel(models);
    return known == null || known.displayName.isEmpty
        ? model
        : known.displayName;
  }

  String settingsLabel(IList<Model> models) => [
    modelLabel(models),
    effort,
    permissionMode.modeLabel,
  ].where((part) => part.isNotEmpty).join(" · ");

  int? get contextPercent => !context.hasMaxTokens() || context.maxTokens == 0
      ? null
      : (context.usedTokens.toInt() * 100 / context.maxTokens.toInt()).round();

  int get connectedServers => mcpServers
      .where((server) => server.status == McpStatus.MCP_STATUS_CONNECTED)
      .length;

  bool get duringTurn => switch (turn) {
    TurnState.TURN_STATE_WORKING ||
    TurnState.TURN_STATE_WAITING_FOR_YOU ||
    TurnState.TURN_STATE_STARTING => true,
    TurnState.TURN_STATE_UNSPECIFIED ||
    TurnState.TURN_STATE_IDLE ||
    TurnState.TURN_STATE_FAILED => false,
  };
}

extension McpLabel on McpStatus {
  String get label => switch (this) {
    McpStatus.MCP_STATUS_CONNECTED => "connected",
    McpStatus.MCP_STATUS_FAILED => "failed",
    McpStatus.MCP_STATUS_NEEDS_SIGN_IN => "needs sign-in",
    McpStatus.MCP_STATUS_DISABLED => "disabled",
    McpStatus.MCP_STATUS_PENDING => "connecting",
    McpStatus.MCP_STATUS_UNSPECIFIED => "unknown",
  };
}
