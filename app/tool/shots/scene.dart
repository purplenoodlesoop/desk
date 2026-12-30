import "package:desk/claude/model/transcript.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fixnum/fixnum.dart";
import "package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart";

final class Scene {
  const Scene();

  Tab claude(
    String id,
    String name, [
    Attention? attention,
    Activity? activity,
  ]) => Tab(
    id: id,
    projectId: id.split("/").first,
    name: name,
    kind: TabKind.TAB_KIND_CLAUDE,
    attention: attention ?? Attention.ATTENTION_NONE,
    activity: activity ?? Activity.ACTIVITY_IDLE,
  );

  Tab shell(String id, String name) => Tab(
    id: id,
    projectId: id.split("/").first,
    name: name,
    kind: TabKind.TAB_KIND_SHELL,
    attention: Attention.ATTENTION_NONE,
  );

  Split row(String id, double ratio, Split first, Split second) => Split(
    node: .branch(
      Branch(
        id: id,
        axis: Axis.AXIS_ROW,
        ratio: ratio,
        first: first,
        second: second,
      ),
    ),
  );

  Split column(String id, double ratio, Split first, Split second) => Split(
    node: .branch(
      Branch(
        id: id,
        axis: Axis.AXIS_COLUMN,
        ratio: ratio,
        first: first,
        second: second,
      ),
    ),
  );

  WorkspaceSnapshot get workspace => WorkspaceSnapshot(
    projects: [
      Project(
        id: "desk",
        name: "desk",
        folder: "/Users/you/src/desk",
        tabs: [
          claude(
            "desk/focus",
            "focus invariant",
            null,
            Activity.ACTIVITY_WORKING,
          ),
          claude(
            "desk/ci",
            "ci fix",
            Attention.ATTENTION_NEEDS_YOU,
            Activity.ACTIVITY_WAITING,
          ),
          shell("desk/zsh", "zsh"),
          claude("desk/docs", "docs", Attention.ATTENTION_UNSEEN),
          shell("desk/nix", "nix build"),
        ],
        focusedTab: "desk/focus",
        attention: Attention.ATTENTION_NEEDS_YOU,
        working: 1,
        waiting: 1,
      ),
      Project(
        id: "atlas",
        name: "atlas",
        folder: "/Users/you/src/atlas",
        tabs: [
          claude("atlas/matters", "matters"),
          claude("atlas/app", "app", null, Activity.ACTIVITY_WORKING),
          shell("atlas/build", "ssh build"),
        ],
        focusedTab: "atlas/matters",
        attention: Attention.ATTENTION_UNSEEN,
        working: 1,
      ),
      Project(id: "loop", name: "loop", folder: "/x/loop", working: 2),
      Project(
        id: "orbit",
        name: "orbit",
        folder: "/Users/you/src/orbit",
        attention: Attention.ATTENTION_UNSEEN,
      ),
      Project(
        id: "nixos",
        name: "nixos-config",
        folder: "/Users/you/.config/nixos-config",
        tabs: [shell("nixos/switch", "switch")],
        focusedTab: "nixos/switch",
      ),
    ],
    window: WindowLayout(
      root: row(
        "screen",
        0.592,
        row(
          "desk-left",
          0.535,
          Split(node: const .leaf("desk/focus")),
          column(
            "desk-right",
            0.556,
            Split(node: const .leaf("desk/ci")),
            Split(node: const .leaf("desk/zsh")),
          ),
        ),
        Split(node: const .leaf("atlas/matters")),
      ),
      focusedTab: "desk/focus",
    ),
  );

  /// Tabs of three projects side by side.
  WorkspaceSnapshot get forge => WorkspaceSnapshot(
    projects: [
      Project(
        id: "loop",
        name: "loop",
        folder: "/srv/loop",
        focusedTab: "loop/41-verify",
        tabs: [
          for (final (id, role, hidden) in [
            ("loop/41-build", "build", false),
            ("loop/41-verify", "verify", false),
            ("loop/41-brief", "brief", true),
          ])
            Tab(
              id: id,
              projectId: "loop",
              name: "#41 · $role",
              kind: TabKind.TAB_KIND_CLAUDE,
              activity: role == "build"
                  ? Activity.ACTIVITY_WORKING
                  : Activity.ACTIVITY_IDLE,
              labels: {
                "source": "loop",
                "ticket": "41",
                "role": role,
                "link": "https://board.example/tickets/41",
                if (hidden) "hidden": "yes",
              }.entries,
            ),
        ],
      ),
    ],
    window: WindowLayout(
      focusedTab: "loop/41-verify",
      root: row(
        "loop",
        0.5,
        Split(node: const .leaf("loop/41-build")),
        Split(node: const .leaf("loop/41-verify")),
      ),
    ),
  );

  WorkspaceSnapshot get workMac => WorkspaceSnapshot(
    projects: [
      Project(
        id: "work",
        name: "work",
        folder: "/Users/you/work",
        focusedTab: "work/standup",
        tabs: [claude("work/standup", "standup")],
      ),
    ],
    window: WindowLayout(
      focusedTab: "work/standup",
      root: Split(node: const .leaf("work/standup")),
    ),
  );

  Split get threeProjects => row(
    "three",
    0.36,
    Split(node: const .leaf("desk/focus")),
    row(
      "three-right",
      0.5,
      Split(node: const .leaf("atlas/matters")),
      Split(node: const .leaf("nixos/switch")),
    ),
  );

  StatusSnapshot get status => StatusSnapshot(
    usage: Usage(
      known: true,
      plan: "Max",
      windows: [
        UsageWindow(
          kind: "seven_day",
          label: "Weekly limit",
          utilization: 0.84,
          status: LimitStatus.LIMIT_STATUS_WARNING,
          resetsAt: Timestamp.fromDateTime(DateTime(2026, 12, 17, 10)),
        ),
        UsageWindow(
          kind: "seven_day_fable",
          label: "Weekly Fable limit",
          utilization: 0.12,
          status: LimitStatus.LIMIT_STATUS_ALLOWED,
          resetsAt: Timestamp.fromDateTime(DateTime(2026, 12, 17, 10)),
        ),
      ],
    ),
    signIn: SignIn(admitted: true),
    plans: [
      PlanUsage(
        agentId: "codex",
        name: "Codex",
        usage: Usage(
          known: true,
          plan: "Prolite",
          windows: [
            UsageWindow(
              kind: "primary",
              label: "Weekly limit",
              utilization: 0.03,
              status: LimitStatus.LIMIT_STATUS_ALLOWED,
              resetsAt: Timestamp.fromDateTime(DateTime(2027, 1, 6, 4)),
            ),
          ],
        ),
      ),
    ],
    claudeCheck: ClaudeCheck(
      version: "2.1.358",
      checkedAt: ago(600),
      isAsExpected: true,
    ),
  );

  /// Claude Code as the owner has it told when it has changed.
  StatusSnapshot get changedClaude => status.deepCopy()
    ..claudeCheck = ClaudeCheck(
      version: "2.1.359",
      checkedAt: ago(60),
      news: [
        ClaudeNews(
          id: "a",
          kind: ClaudeNewsKind.CLAUDE_NEWS_KIND_DIFFERENT,
          version: "2.1.359",
          since: ago(60),
          findings: [
            "at the end of a turn it doesn't say which timers are set",
          ],
        ),
      ],
    );

  ClaudeTabState state(String tab, TurnState turn, String mode, int percent) =>
      ClaudeTabState(
        tabId: tab,
        turn: turn,
        model: "claude-opus-5-5",
        effort: "high",
        permissionMode: mode,
        context: ContextUsage(
          usedTokens: Int64(percent * 2000),
          maxTokens: Int64(200000),
        ),
      );

  Timestamp ago(int seconds) => Timestamp.fromDateTime(
    DateTime.now().subtract(Duration(seconds: seconds)),
  );

  Liveness live(Phase phase, {int agents = 0}) => Liveness(
    turnStartedAt: ago(64),
    phase: phase,
    tool: phase == Phase.PHASE_TOOL ? "Bash" : "",
    toolSummary: phase == Phase.PHASE_TOOL ? "nix flake check" : "",
    runningTools: phase == Phase.PHASE_TOOL ? 1 : 0,
    outputTokens: Int64(1234),
    thought:
        "Checking that every split keeps exactly one focused leaf, "
        "then the zoom case",
    runningSubagents: agents,
    retry: phase == Phase.PHASE_RETRYING
        ? Retry(
            attempt: 2,
            maxAttempts: 10,
            nextAt: Timestamp.fromDateTime(
              DateTime.now().add(const Duration(seconds: 4)),
            ),
            error: "overloaded",
            httpStatus: 529,
          )
        : null,
  );

  List<Run> get runs => [
    Run(
      id: "a1",
      toolUseId: "ta",
      kind: RunKind.RUN_KIND_AGENT,
      agentType: "Explore",
      description: "Find every path that cancels a wake-up",
      status: RunStatus.RUN_STATUS_RUNNING,
      startedAt: ago(42),
      tokens: Int64(12400),
      toolUses: 7,
      lastTool: "Grep",
      lastSummary: "cancelWake",
    ),
    Run(
      id: "a2",
      toolUseId: "tb",
      kind: RunKind.RUN_KIND_AGENT,
      agentType: "general-purpose",
      description: "Review the scheduler change",
      background: true,
      status: RunStatus.RUN_STATUS_RUNNING,
      startedAt: ago(130),
      tokens: Int64(31800),
      toolUses: 18,
      summary: "Reading the claim query and its tests",
    ),
    Run(
      id: "b1",
      kind: RunKind.RUN_KIND_SHELL,
      command: "npm run dev",
      description: "Start the dev server",
      background: true,
      status: RunStatus.RUN_STATUS_RUNNING,
      startedAt: ago(250),
      hasOutput: true,
    ),
    Run(
      id: "a3",
      kind: RunKind.RUN_KIND_AGENT,
      agentType: "Plan",
      description: "Plan the focus tree",
      status: RunStatus.RUN_STATUS_COMPLETED,
      startedAt: ago(400),
      endedAt: ago(330),
      tokens: Int64(45200),
      toolUses: 23,
    ),
  ];

  IMap<String, Transcript> get transcripts => IMap({
    "desk/focus": Transcript.loaded(
      sequence: 1,
      state: state("desk/focus", TurnState.TURN_STATE_WORKING, "auto", 42)
        ..weekShare = 0.07
        ..mcpServers.addAll([
          for (final name in ["kb", "linear", "figma"])
            McpServer(name: name, status: McpStatus.MCP_STATUS_CONNECTED),
        ])
        ..tasks.addAll([
          TaskItem(
            content: "One tree type for window and splits",
            status: TaskStatus.TASK_STATUS_COMPLETED,
          ),
          TaskItem(
            content: "Focus as part of the tree",
            status: TaskStatus.TASK_STATUS_IN_PROGRESS,
            activeForm: "Making focus part of the tree",
          ),
          TaskItem(
            content: "Property test for every operation",
            status: TaskStatus.TASK_STATUS_PENDING,
          ),
        ])
        ..queue.add(
          QueuedMessage(id: "q1", text: "Also cover zoom in the property test"),
        )
        ..liveness = live(Phase.PHASE_THINKING),
      items: IList([
        Item(
          id: "1",
          at: Timestamp.fromDateTime(DateTime.now()),
          content: const .userText(
            "Keep exactly one focused tab through split, close and zoom.",
          ),
        ),
        Item(id: "2", content: const .thinking("Considering the tree.")),
        Item(
          id: "3",
          content: const .assistantText(
            "Focus becomes part of the tree, so an invalid state "
            "can't be built.",
          ),
        ),
        Item(
          id: "4",
          content: .toolCall(
            ToolCall(
              toolUseId: "t1",
              name: "Edit",
              summary: "backend/src/layout/tree.ts",
              done: true,
              diff:
                  "--- a\n+++ b\n"
                  '-  | { kind: "branch"; ratio: number; first: Tree; '
                  "second: Tree }\n"
                  '+  | { kind: "branch"; ratio: Ratio; first: Tree; '
                  "second: Tree }",
            ),
          ),
        ),
        Item(id: "5", content: const .assistantText("Now the property test")),
      ]),
    ),
    "desk/ci": Transcript.loaded(
      sequence: 1,
      state: state(
        "desk/ci",
        TurnState.TURN_STATE_WAITING_FOR_YOU,
        "default",
        18,
      ),
      items: IList([
        Item(
          id: "1",
          content: const .assistantText("Fixed buf.yaml. Checking the flake."),
        ),
        Item(
          id: "2",
          content: .permission(
            PermissionRequest(
              requestId: "p1",
              toolName: "Bash",
              summary: "nix flake check",
            ),
          ),
        ),
      ]),
    ),
    "atlas/app": Transcript.unloaded(
      state: state("atlas/app", TurnState.TURN_STATE_WORKING, "auto", 30)
        ..liveness = live(Phase.PHASE_TOOL, agents: 3),
    ),
    "atlas/matters": Transcript.loaded(
      sequence: 1,
      state: state("atlas/matters", TurnState.TURN_STATE_IDLE, "auto", 7),
      items: IList([
        Item(
          id: "1",
          content: const .userText("Why was the matter's wake-up cancelled?"),
        ),
        Item(
          id: "2",
          content: const .assistantText(
            "It was cancelled in the minute it came due, before the "
            "scheduler took it. The cancel now waits for the scheduler's "
            "claim, and a test covers that minute.",
          ),
        ),
        Item(
          id: "3",
          content: .toolCall(
            ToolCall(
              toolUseId: "t2",
              name: "Bash",
              summary: "cabal test core-test",
              done: true,
            ),
          ),
        ),
        Item(id: "4", content: const .assistantText("All 212 tests pass.")),
        Item(id: "5", content: .workedMs(Int64(192000))),
      ]),
    ),
  });

  IMap<String, IList<Model>> get models => IMap({
    for (final tab in ["desk/focus", "desk/ci", "atlas/matters"])
      tab: IList([
        Model(
          value: "claude-opus-5-5",
          displayName: "Opus 5.5",
          efforts: ["low", "medium", "high"],
        ),
      ]),
  });
}
