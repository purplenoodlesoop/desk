import "package:desk/claude/model/transcript.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fixnum/fixnum.dart";
import "package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart";

/// A conversation that Codex goes on with after Claude, and a fork of it.
final class Falcon {
  const Falcon();

  static const _folder = "/Users/you/falcon";

  Tab get _queue => Tab(
    id: "falcon/queue",
    projectId: "falcon",
    name: "Offline queue",
    kind: TabKind.TAB_KIND_CLAUDE,
  );

  /// Claude has the conversation still.
  WorkspaceSnapshot get before => WorkspaceSnapshot(
    projects: [
      Project(
        id: "falcon",
        name: "falcon",
        folder: _folder,
        focusedTab: "falcon/queue",
        tabs: [
          _queue,
          Tab(
            id: "falcon/fork",
            projectId: "falcon",
            name: "Offline queue",
            kind: TabKind.TAB_KIND_CLAUDE,
            forkedFrom: "falcon/queue",
          ),
          Tab(
            id: "falcon/notes",
            projectId: "falcon",
            name: "Release notes",
            kind: TabKind.TAB_KIND_CLAUDE,
          ),
          Tab(
            id: "falcon/zsh",
            projectId: "falcon",
            name: "zsh",
            kind: TabKind.TAB_KIND_SHELL,
          ),
        ],
      ),
    ],
    agents: [Agent(id: "codex", name: "Codex", available: true)],
    window: WindowLayout(
      focusedTab: "falcon/queue",
      root: Split(
        node: .branch(
          Branch(
            id: "queue-fork",
            axis: Axis.AXIS_ROW,
            ratio: 0.6,
            first: Split(node: const .leaf("falcon/queue")),
            second: Split(node: const .leaf("falcon/fork")),
          ),
        ),
      ),
    ),
  );

  WorkspaceSnapshot get workspace {
    final now = before;
    now.projects.first.tabs.first
      ..kind = TabKind.TAB_KIND_AGENT
      ..agentId = "codex"
      ..agentName = "Codex";
    return now;
  }

  Timestamp _at(int hour, int minute) => Timestamp.fromDateTime(
    DateTime.now().copyWith(hour: hour, minute: minute),
  );

  Item _owner(String id, String text, int hour, int minute) =>
      Item(id: id, at: _at(hour, minute), content: .userText(text));

  Item _tool(String id, String name, String summary) => Item(
    id: id,
    content: .toolCall(
      ToolCall(toolUseId: id, name: name, summary: summary, done: true),
    ),
  );

  List<Item> get _claudes => [
    _owner("1", "Keep the queue in a file, one line for each message.", 14, 2),
    _tool("2", "Edit", "lib/queue.dart"),
    Item(
      id: "3",
      content: const .assistantText(
        "The queue is written to `queue.jsonl` now and read again at the "
        "start.",
      ),
    ),
  ];

  ClaudeTabState _state(String tab, String model) => ClaudeTabState(
    tabId: tab,
    turn: TurnState.TURN_STATE_IDLE,
    model: model,
    effort: "high",
    permissionMode: "auto",
    context: ContextUsage(usedTokens: Int64(18000), maxTokens: Int64(200000)),
  );

  Loaded _loaded(ClaudeTabState state, List<Item> items) =>
      Loaded(sequence: 1, state: state, items: items.lock);

  Transcript get _fork => _loaded(_state("falcon/fork", "claude-opus-5-6"), [
    ..._claudes,
    Item(
      id: "f",
      at: _at(14, 9),
      content: .forkOrigin(
        ForkOrigin(tabId: "falcon/queue", tabName: "Offline queue"),
      ),
    ),
    _owner("4", "Try it with SQLite instead.", 14, 11),
    _tool("5", "Read", "lib/queue.dart"),
    Item(
      id: "6",
      content: const .assistantText(
        "The file version is in the folder already. SQLite stands beside it "
        "now, so that you can compare the two.",
      ),
    ),
  ]);

  IMap<String, Transcript> get said => IMap({
    "falcon/fork": _fork,
    "falcon/queue": _loaded(_state("falcon/queue", "gpt-6.3-astra"), [
      ..._claudes,
      Item(
        id: "c",
        content: .agentChange(
          AgentChange(
            agentId: "codex",
            agentName: "Codex",
            formerName: "Claude",
          ),
        ),
      ),
      _owner("4", "Test what happens when the disk is full.", 14, 9),
      _tool("5", "Run", "dart test test/queue_full_test.dart"),
      Item(
        id: "6",
        content: const .assistantText(
          "A full disk loses the last message. It could stay in memory and be "
          "tried again when there is room.",
        ),
      ),
    ]),
  });

  /// Gone back in, with a message that waits for its pictures to be taken.
  IMap<String, Transcript> get wentBack => IMap({
    "falcon/fork": _fork,
    "falcon/queue": _loaded(
      _state("falcon/queue", "gpt-6.3-astra")
        ..canBringBack = true
        ..queue.add(
          QueuedMessage(
            id: "q",
            text: "Does it look like this?",
            images: [Image(key: "k")],
          ),
        ),
      [
        ..._claudes,
        Item(
          id: "n",
          content: const .notice(
            "Codex does not take images, so the queued message with them was "
            "not sent. Take it out of the queue, or let another agent go on.",
          ),
        ),
      ],
    ),
  });

  /// Claude works on it, with a message that waits, and [next] is to go on.
  IMap<String, Transcript> running({String next = ""}) => IMap({
    "falcon/fork": _fork,
    "falcon/queue": _loaded(
      _state("falcon/queue", "claude-opus-5-6")
        ..turn = TurnState.TURN_STATE_WORKING
        ..liveness = Liveness(
          turnStartedAt: Timestamp.fromDateTime(
            DateTime.now().subtract(const Duration(seconds: 64)),
          ),
          phase: Phase.PHASE_TOOL,
          tool: "Edit",
          runningTools: 1,
          outputTokens: Int64(1234),
        )
        ..nextAgent = next
        ..nextSettings = NextSettings(
          model: "gpt-6.3-astra",
          effort: "high",
          permissionMode: "auto",
          models: [_astra],
        )
        ..queue.add(
          QueuedMessage(
            id: "q",
            text: "Test what happens when the disk is full.",
          ),
        ),
      _claudes.sublist(0, 2),
    ),
  });

  Model _model(String value, String name) =>
      Model(value: value, displayName: name, efforts: ["medium", "high"]);

  Model get _astra => _model("gpt-6.3-astra", "GPT-6.3 Astra");

  IMap<String, IList<Model>> models(WorkspaceSnapshot of) => IMap({
    for (final tab in of.projects.first.tabs)
      tab.id: tab.kind == TabKind.TAB_KIND_AGENT
          ? [_astra].lock
          : [
              _model("claude-opus-5-6", "Opus 5.6"),
              _model("claude-sonnet-5-6", "Sonnet 5.6"),
              _model("claude-haiku-5-5", "Haiku 5.5"),
            ].lock,
  });
}
