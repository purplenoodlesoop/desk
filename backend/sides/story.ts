/* What is asked of both backends, one call after another, and what Claude Code
   says to each message. All of it is invented. */

export type Line = Readonly<Record<string, unknown>>;

export type Step =
  | { readonly say: Line }
  /** Whether a tool may run. Claude Code may need no answer any more. */
  | { readonly ask: Line; readonly withdrawn?: true }
  | { readonly rest: number }
  /** The process ends with this status. */
  | { readonly end: number }
  /** So many timers the session has set itself from now on. */
  | { readonly timers: number }
  /** A file under the home folder. */
  | { readonly write: string; readonly text: string };

/* `running` stands for the model that runs. */
const reply = (id: string, content: readonly object[], parent: string | null = null, more: object = {}): Step => ({
  say: { type: "assistant", message: { id, type: "message", role: "assistant", model: "running", content, stop_reason: null, stop_sequence: null, usage: { input_tokens: 10, output_tokens: 5 } }, parent_tool_use_id: parent, ...more },
});
const system = (subtype: string, more: object): Step => ({ say: { type: "system", subtype, ...more } });
const stream = (event: object): Step => ({ say: { type: "stream_event", event, parent_tool_use_id: null } });
const result = (id: string, content: string, outcome: object = {}): Step => ({
  say: { type: "user", message: { role: "user", content: [{ type: "tool_result", tool_use_id: id, content }] }, parent_tool_use_id: null, tool_use_result: outcome },
});

export const turns: Readonly<Record<string, readonly Step[]>> = {
  hello: [
    stream({ type: "message_start", message: { id: "m1", type: "message", role: "assistant", model: "claude-opus-5-6", content: [], usage: { input_tokens: 10, output_tokens: 1 } } }),
    stream({ type: "content_block_start", index: 0, content_block: { type: "text", text: "" } }),
    stream({ type: "content_block_delta", index: 0, delta: { type: "text_delta", text: "Good " } }),
    stream({ type: "content_block_delta", index: 0, delta: { type: "text_delta", text: "morning" } }),
    reply("m1", [{ type: "text", text: "Good morning" }]),
    stream({ type: "content_block_stop", index: 0 }),
    stream({ type: "message_stop" }),
  ],
  "look around": [
    reply("m2", [{ type: "text", text: "I look." }]),
    reply("m2", [{ type: "tool_use", id: "t1", name: "Read", input: { file_path: "/work/a.txt" } }]),
    result("t1", "1\tfirst line"),
    reply("m3", [{ type: "tool_use", id: "t2", name: "TodoWrite", input: { todos: [{ content: "Read", status: "completed", activeForm: "Reading" }, { content: "Write", status: "in_progress", activeForm: "Writing" }] } }]),
    result("t2", "ok"),
    reply("m4", [{ type: "text", text: "Done looking." }]),
  ],
  "make a file": [
    reply("m5", [{ type: "tool_use", id: "t3", name: "Bash", input: { command: "touch made.txt", description: "Makes a file" } }]),
    { ask: { tool_name: "Bash", input: { command: "touch made.txt", description: "Makes a file" }, tool_use_id: "t3", permission_suggestions: [] } },
    result("t3", "made"),
    reply("m6", [{ type: "text", text: "It is made." }]),
  ],
  "ask me": [
    reply("m7", [{ type: "tool_use", id: "t4", name: "AskUserQuestion", input: { questions: [{ question: "Which colour?", header: "Colour", multiSelect: false, options: [{ label: "Red", description: "warm" }, { label: "Blue", description: "cold" }] }] } }]),
    { ask: { tool_name: "AskUserQuestion", input: { questions: [{ question: "Which colour?", header: "Colour", multiSelect: false, options: [{ label: "Red", description: "warm" }, { label: "Blue", description: "cold" }] }] }, tool_use_id: "t4" } },
    result("t4", "Blue"),
    reply("m8", [{ type: "text", text: "Blue it is." }]),
  ],
  "take long": [reply("m9", [{ type: "text", text: "This takes a while." }]), { rest: 3_600_000 }],
  "near the limit": [
    { say: { type: "rate_limit_event", rate_limit_info: { status: "allowed_warning", rateLimitType: "seven_day", utilization: 0.9, resetsAt: 4_071_081_600 } } },
    reply("m10", [{ type: "text", text: "Nearly." }]),
  ],
  "past the limit": [
    { say: { type: "rate_limit_event", rate_limit_info: { status: "rejected", rateLimitType: "five_hour", utilization: 1, resetsAt: 4_070_926_800 } } },
    { rest: 3_600_000 },
  ],
  "never mind": [
    reply("m11", [{ type: "tool_use", id: "t5", name: "Bash", input: { command: "make" } }]),
    { ask: { tool_name: "Bash", input: { command: "make" }, tool_use_id: "t5" }, withdrawn: true },
    result("t5", "stopped"),
    reply("m12", [{ type: "text", text: "Never mind." }]),
  ],
  "make a plan": [
    reply("m13", [{ type: "tool_use", id: "t6", name: "ExitPlanMode", input: { plan: "# First\n\nThen second" } }]),
    { ask: { tool_name: "ExitPlanMode", input: { plan: "# First\n\nThen second" }, tool_use_id: "t6" } },
    result("t6", "go on"),
    reply("m14", [{ type: "text", text: "I begin." }]),
  ],
  "run behind": [
    reply("m15", [{ type: "tool_use", id: "t7", name: "Bash", input: { command: "serve --port 1", description: "Serves", run_in_background: true } }]),
    { write: "output.txt", text: "serving\non 1\n" },
    system("task_started", { task_id: "b1", tool_use_id: "t7", description: "Serves", task_type: "local_bash", is_backgrounded: true }),
    result("t7", "Command running in background with ID: b1", { stdout: "", stderr: "", interrupted: false, isImage: false, backgroundTaskId: "b1", backgroundOutputPath: "$home/output.txt" }),
    system("background_tasks_changed", { tasks: [{ task_id: "b1", task_type: "local_bash", description: "Serves" }] }),
    reply("m16", [{ type: "text", text: "It serves." }]),
  ],
  "it has ended": [
    system("task_updated", { task_id: "b1", patch: { status: "completed", end_time: 1_797_717_600_000 } }),
    system("background_tasks_changed", { tasks: [] }),
    system("task_notification", { task_id: "b1", tool_use_id: "t7", status: "completed", output_file: "$home/output.txt", summary: "Serves ended" }),
    reply("m17", [{ type: "text", text: "It ended." }]),
  ],
  "ask another": [
    reply("m18", [{ type: "tool_use", id: "t8", name: "Agent", input: { description: "Counts files", prompt: "Count the files", subagent_type: "general-purpose" } }]),
    system("task_started", { task_id: "a1", tool_use_id: "t8", description: "Counts files", task_type: "local_agent", subagent_type: "general-purpose", is_backgrounded: false }),
    reply("s1", [{ type: "tool_use", id: "t9", name: "Bash", input: { command: "ls | wc -l" } }], "t8"),
    { say: { type: "user", message: { role: "user", content: [{ type: "tool_result", tool_use_id: "t9", content: "3" }] }, parent_tool_use_id: "t8", tool_use_result: {} } },
    system("task_progress", { task_id: "a1", tool_use_id: "t8", description: "Counts files", usage: { total_tokens: 900, tool_uses: 1, duration_ms: 5 }, last_tool_name: "Bash" }),
    reply("s2", [{ type: "text", text: "There are 3." }], "t8"),
    system("task_notification", { task_id: "a1", tool_use_id: "t8", status: "completed", output_file: "", summary: "Counts files", usage: { total_tokens: 1000, tool_uses: 1, duration_ms: 9 } }),
    result("t8", "There are 3.", { status: "completed", agentId: "a1", content: [{ type: "text", text: "There are 3." }], totalToolUseCount: 1, totalDurationMs: 9, totalTokens: 1000 }),
    reply("m19", [{ type: "text", text: "Three files." }]),
  ],
  "end now": [reply("m20", [{ type: "text", text: "I go." }]), { end: 0 }],
  "break now": [reply("m21", [{ type: "text", text: "I break." }]), { end: 3 }],
  "make it short": [
    system("status", { status: "compacting" }),
    system("compact_boundary", { compact_metadata: { trigger: "manual", pre_tokens: 5000 } }),
    system("status", { status: null }),
    reply("m22", [{ type: "text", text: "Shorter now." }]),
  ],
  "try again": [
    system("api_retry", { attempt: 1, max_retries: 10, retry_delay_ms: 50, error_status: 529, error: "overloaded" }),
    { rest: 200 },
    reply("m23", [{ type: "thinking", thinking: "Hm.", signature: "x" }, { type: "text", text: "Now it works." }]),
    { say: { type: "prompt_suggestion", suggestion: "and the tests?" } },
  ],
  "say more": [
    system("local_command_output", { content: "Total cost: $0.50" }),
    system("informational", { content: "Something to know", level: "notice" }),
    system("informational", { content: "Something small", level: "info" }),
    system("commands_changed", { commands: [{ name: "deploy", description: "", argumentHint: "" }] }),
    system("thinking_tokens", { estimated_tokens: 40, estimated_tokens_delta: 40 }),
    reply("m24", [{ type: "text", text: "Said." }]),
  ],
  "fail this": [
    reply("m25", [{ type: "text", text: "API Error: 500" }], null, { error: "server_error" }),
    { say: { type: "result", subtype: "success", is_error: true, result: "API Error: 500", duration_ms: 1, duration_api_ms: 1, num_turns: 1, total_cost_usd: 0.7, usage: {}, modelUsage: {}, permission_denials: [], queued_turn_count: 0 } },
  ],
  "too many": [{ say: { type: "result", subtype: "error_max_turns", is_error: true, errors: ["Reached 5 turns"], duration_ms: 1, duration_api_ms: 1, num_turns: 5, total_cost_usd: 0.9, usage: {}, modelUsage: {}, permission_denials: [], queued_turn_count: 0 } }],
  "not signed in": [reply("m26", [{ type: "text", text: "Please run /login" }], null, { error: "authentication_failed" })],
  "edit it": [
    reply("m27", [{ type: "tool_use", id: "t10", name: "Edit", input: { file_path: "/work/a.txt", old_string: "one", new_string: "two" } }]),
    result("t10", "The file was changed.", { filePath: "/work/a.txt", structuredPatch: [{ oldStart: 1, oldLines: 1, newStart: 1, newLines: 1, lines: ["-one", "+two"] }] }),
    reply("m28", [{ type: "tool_use", id: "t11", name: "Bash", input: { command: "false" } }]),
    { say: { type: "user", message: { role: "user", content: [{ type: "tool_result", tool_use_id: "t11", content: "Exit code 1", is_error: true }] }, parent_tool_use_id: null, tool_use_result: "Error: Exit code 1" } },
    reply("m29", [{ type: "text", text: "Edited." }]),
  ],
  "take a moment": [reply("m30", [{ type: "text", text: "Wait." }]), { rest: 4000 }, reply("m31", [{ type: "text", text: "There it is." }])],
  "on another": [
    { say: { type: "assistant", message: { id: "m34", type: "message", role: "assistant", model: "claude-haiku-5-5", content: [{ type: "text", text: "Another one." }], usage: { input_tokens: 1, output_tokens: 1 } }, parent_tool_use_id: null } },
    { rest: 200 },
  ],
  "remind me": [
    reply("m35", [{ type: "tool_use", id: "t12", name: "CronCreate", input: { cron: "0 9 * * *", prompt: "go on", recurring: true } }]),
    { timers: 1 },
    result("t12", "Scheduled"),
    reply("m36", [{ type: "text", text: "I will." }]),
  ],
  "forget it": [
    reply("m37", [{ type: "tool_use", id: "t13", name: "CronDelete", input: { id: "cron-0" } }]),
    { timers: 0 },
    result("t13", "Cancelled"),
    reply("m38", [{ type: "text", text: "Forgotten." }]),
  ],
  "tell the others": [
    reply("m39", [{ type: "tool_use", id: "t14", name: "SendMessage", input: { to: "api-worker", message: "It is done" } }]),
    result("t14", "Sent"),
    reply("m40", [{ type: "text", text: "Told." }]),
  ],
  "take longer": [reply("m32", [{ type: "text", text: "Slowly." }]), { rest: 9000 }, reply("m33", [{ type: "text", text: "At last." }])],
  else: [reply("m0", [{ type: "text", text: "Yes." }])],
};

/** A call, or what happens to deskd beside the calls. `$name` stands for what
    an earlier call called `name` gave. */
export type Call = {
  /** Or one of these: `rest`; `running` tells which tabs have a process; `stop`, then `start`; `install`, by which deskd hands
      over to the next package; `mark` keeps the number of the last event, and
      `catch up` listens once more from there; `forget` has a number that
      nobody has any more. */
  readonly call: string;
  readonly with?: object;
  /** Keeps a field of the answer: `{ tab: "tabId" }`. */
  readonly keep?: Readonly<Record<string, string>>;
  /** Waits until this turn state is told of the tab, before the next call. */
  readonly until?: readonly [string, string];
};

const alone = { alone: {} };
const send = (tab: string, text: string, state: string): Call => ({ call: "Claude/Send", with: { tabId: tab, text, priority: "PRIORITY_NEXT" }, until: [tab, state] });

const picture = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==";

const day: readonly Call[] = [
  { call: "Workspace/Get" },
  { call: "Workspace/AddProject", with: { folder: "$work" }, keep: { project: "projectId" } },
  { call: "Workspace/AddProject", with: { folder: "$work" } },
  { call: "Workspace/AddProject", with: { folder: "relative" } },
  { call: "Workspace/AddProject", with: { folder: "/nowhere/at/all" } },
  { call: "Workspace/RenameProject", with: { projectId: "$project", name: "The work" } },
  { call: "Workspace/RenameProject", with: { projectId: "none", name: "x" } },
  { call: "Status/GetStatus" },
  { call: "Tabs/Open", with: { projectId: "$project", placement: alone } },
  { call: "Tabs/Open", with: { projectId: "none", newClaude: {}, placement: alone } },
  { call: "Tabs/Open", with: { projectId: "$project", newClaude: {}, labels: { "a b": "x" } } },
  { call: "Tabs/Open", with: { projectId: "$project", newAgent: { agentId: "nobody" } } },
  { call: "Tabs/Open", with: { projectId: "$project", newAgent: { agentId: "opencode" } } },
  { call: "Tabs/Open", with: { projectId: "$project", attachClaude: { sessionId: "11111111-1111-4111-8111-111111111111" } } },
  { call: "Tabs/Open", with: { projectId: "$project", newClaude: {}, placement: alone }, keep: { a: "tabId" } },
  { call: "Claude/History", with: { tabId: "$a" } },
  { call: "Claude/History", with: { tabId: "none" } },
  send("$a", "hello", "TURN_STATE_IDLE"),
  { call: "Claude/History", with: { tabId: "$a" } },
  send("$a", "look around", "TURN_STATE_IDLE"),
  send("$a", "make a file", "TURN_STATE_WAITING_FOR_YOU"),
  { call: "Workspace/ShowNextNeedingYou" },
  { call: "Claude/Answer", with: { tabId: "$a", requestId: "nothing", allow: {} } },
  { call: "Claude/Answer", with: { tabId: "$a", requestId: "$question" } },
  { call: "Claude/Answer", with: { tabId: "$a", requestId: "$question", allow: {} }, until: ["$a", "TURN_STATE_IDLE"] },
  send("$a", "ask me", "TURN_STATE_WAITING_FOR_YOU"),
  { call: "Claude/Answer", with: { tabId: "$a", requestId: "$question", answers: { answers: { "Which colour?": "Blue" } } }, until: ["$a", "TURN_STATE_IDLE"] },
  { call: "Claude/Prompts", with: { tabId: "$a" } },
  { call: "Claude/History", with: { tabId: "$a", paged: true, brief: true } },
  { call: "Claude/Search", with: { query: "looking" } },
  { call: "Claude/Search", with: { query: " " } },
  { call: "Claude/ReadItem", with: { tabId: "$a", itemId: "none" } },
  { call: "Claude/ListModels", with: { tabId: "$a" } },
  { call: "Claude/SetModel", with: { tabId: "$a", model: "claude-next-6" } },
  { call: "Claude/ListModels", with: { tabId: "$a" } },
  { call: "Claude/SetEffort", with: { tabId: "$a", effort: "low" } },
  { call: "Claude/SetEffort", with: { tabId: "$a", effort: "huge" } },
  { call: "Claude/SetPermissionMode", with: { tabId: "$a", mode: "plan" } },
  { call: "Claude/SetPermissionMode", with: { tabId: "$a", mode: "wild" } },
  { call: "Claude/ReconnectMcp", with: { tabId: "$a", name: "mail" } },
  { call: "Claude/ToggleMcp", with: { tabId: "$a", name: "board", enabled: false } },
  // What is queued.
  send("$a", "take long", "TURN_STATE_WORKING"),
  { call: "Claude/Send", with: { tabId: "$a", text: "one", priority: "PRIORITY_NEXT" }, keep: { one: "queuedId" } },
  { call: "Claude/Send", with: { tabId: "$a", text: "two", priority: "PRIORITY_NEXT" }, keep: { two: "queuedId" } },
  { call: "Claude/EditQueued", with: { tabId: "$a", queuedId: "$one", text: "one more" } },
  { call: "Claude/EditQueued", with: { tabId: "$a", queuedId: "none", text: "x" } },
  { call: "Claude/ReorderQueued", with: { tabId: "$a", queuedIds: ["$two"] } },
  { call: "Claude/ReorderQueued", with: { tabId: "$a", queuedIds: ["$two", "$one"] } },
  { call: "Claude/DropQueued", with: { tabId: "$a", queuedId: "$two" } },
  { call: "Tabs/Close", with: { tabId: "$a" } },
  { call: "Claude/Interrupt", with: { tabId: "$a" }, until: ["$a", "TURN_STATE_IDLE"] },
  { call: "Claude/Interrupt", with: { tabId: "$a" } },
  send("$a", "and on", "TURN_STATE_IDLE"),
  { call: "Claude/History", with: { tabId: "$a" } },
  // Drafts and pictures.
  { call: "Claude/SaveDraft", with: { tabId: "$a", draft: { text: "not yet", images: [{ mediaType: "image/png", data: picture }] } }, keep: { picture: "draft.images.0.key" } },
  { call: "Claude/SaveDraft", with: { tabId: "$a", draft: { text: "", images: [{ mediaType: "image/tiff", data: picture }] } } },
  { call: "Claude/ReadImage", with: { key: "$picture" } },
  { call: "Claude/ReadImage", with: { key: "none" } },
  { call: "Claude/Send", with: { tabId: "$a", text: "", images: [{ mediaType: "image/png", key: "none" }] } },
  { call: "Claude/Send", with: { tabId: "$a", text: "see", images: [{ mediaType: "image/png", key: "$picture" }], priority: "PRIORITY_NEXT" }, until: ["$a", "TURN_STATE_IDLE"] },
  // The window.
  { call: "Tabs/Open", with: { projectId: "$project", newClaude: {}, placement: { beside: { tabId: "$a", edge: "EDGE_RIGHT" } }, labels: { source: "board", ticket: "#12", role: "build" }, model: "opus", effort: "high", permissionMode: "plan", prompt: "hello" }, keep: { b: "tabId" }, until: ["$b", "TURN_STATE_IDLE"] },
  { call: "Tabs/Rename", with: { tabId: "$a", name: "Mine" } },
  { call: "Tabs/SetLabels", with: { tabId: "$b", labels: { role: "", stage: "done" } } },
  { call: "Tabs/Reorder", with: { projectId: "$project", tabIds: ["$b", "$a"] } },
  { call: "Tabs/Reorder", with: { projectId: "$project", tabIds: ["$b"] } },
  { call: "Tabs/Focus", with: { tabId: "$a" } },
  { call: "Tabs/Zoom", with: { tabId: "$a" } },
  { call: "Tabs/Zoom", with: { tabId: "$a" } },
  { call: "Tabs/SplitInto", with: { tabId: "$b", targetTabId: "$a", edge: "EDGE_BELOW" } },
  { call: "Tabs/SplitInto", with: { tabId: "$b", targetTabId: "$a" } },
  { call: "Tabs/Hide", with: { tabId: "$b" } },
  { call: "Tabs/Hide", with: { tabId: "$b" } },
  { call: "Tabs/Unsplit", with: { tabId: "$b" } },
  { call: "Workspace/ShowProject", with: { projectId: "$project" } },
  { call: "Workspace/HideProject", with: { projectId: "$project" } },
  { call: "Workspace/Resize", with: { branchId: "none", ratio: 0.3 } },
  { call: "Workspace/SetSidebar", with: { sidebar: { width: 5000, collapsed: true, foldedMachines: ["forge", "forge"] } } },
  { call: "Workspace/FoldProject", with: { projectId: "$project", folding: "FOLDING_CLOSED" } },
  { call: "Workspace/ReorderProjects", with: { projectIds: [] } },
  { call: "Workspace/ReportView", with: { windowFocused: true, shownTabIds: ["$a", "@forge/x/y"] } },
  { call: "Workspace/MarkSeen", with: { tabIds: ["$a", "$b"] } },
  { call: "Workspace/ShowNextNeedingYou" },
  // Shells.
  { call: "Tabs/Open", with: { projectId: "$project", newShell: { command: "printf shown; exit 3" }, placement: alone }, keep: { s: "tabId" }, until: ["$s", "exited"] },
  { call: "Shell/Read", with: { tabId: "$s" } },
  { call: "Shell/Read", with: { tabId: "$a" } },
  { call: "Shell/Write", with: { tabId: "none", data: "YQ==" } },
  { call: "Shell/ResizeTerminal", with: { tabId: "$s", columns: 100, rows: 40 } },
  { call: "Claude/Send", with: { tabId: "$s", text: "x" } },
  { call: "Tabs/Close", with: { tabId: "$s" } },
  // The limits.
  send("$a", "near the limit", "TURN_STATE_IDLE"),
  { call: "Status/GetStatus" },
  { call: "Claude/ReadRunOutput", with: { tabId: "$a", runId: "none" } },
  { call: "Claude/StopRun", with: { tabId: "$a", runId: "none" } },
  send("$a", "past the limit", "TURN_STATE_IDLE"),
  { call: "Claude/Send", with: { tabId: "$a", text: "more", priority: "PRIORITY_NEXT" } },
  { call: "Status/GetStatus" },
  { call: "Claude/History", with: { tabId: "$a" } },
  { call: "Tabs/Close", with: { tabId: "$a", duringTurnConfirmed: true } },
  { call: "Tabs/Close", with: { tabId: "$a" } },
  { call: "Workspace/RemoveProject", with: { projectId: "$project" } },
  { call: "Workspace/Get" },
];

const project: readonly Call[] = [{ call: "Workspace/AddProject", with: { folder: "$work" }, keep: { project: "projectId" } }];
const open = (name: string, more: object = {}): Call => ({ call: "Tabs/Open", with: { projectId: "$project", newClaude: {}, placement: alone, ...more }, keep: { [name]: "tabId" } });
const idle = "TURN_STATE_IDLE";
const waiting = "TURN_STATE_WAITING_FOR_YOU";
const working = "TURN_STATE_WORKING";
const history = (tab: string, more: object = {}): Call => ({ call: "Claude/History", with: { tabId: tab, ...more } });

/* Every kind of thing that Claude Code says in a turn. */
const kinds: readonly Call[] = [
  ...project,
  open("a"),
  send("$a", "make a file", waiting),
  { call: "Claude/Answer", with: { tabId: "$a", requestId: "$question", deny: { message: "Not that one" } }, until: ["$a", idle] },
  send("$a", "never mind", idle),
  { call: "Claude/Answer", with: { tabId: "$a", requestId: "$question", allow: {} } },
  send("$a", "make a plan", waiting),
  { call: "Claude/Answer", with: { tabId: "$a", requestId: "$question", allow: {} }, until: ["$a", idle] },
  send("$a", "make a plan", waiting),
  { call: "Claude/Interrupt", with: { tabId: "$a" }, until: ["$a", idle] },
  send("$a", "run behind", idle),
  { call: "Claude/ReadRunOutput", with: { tabId: "$a", runId: "b1" } },
  { call: "Tabs/Close", with: { tabId: "none" } },
  { call: "Claude/StopRun", with: { tabId: "$a", runId: "b1" } },
  send("$a", "it has ended", idle),
  send("$a", "ask another", idle),
  send("$a", "edit it", idle),
  send("$a", "make it short", idle),
  send("$a", "try again", idle),
  send("$a", "say more", idle),
  send("$a", "fail this", idle),
  send("$a", "too many", idle),
  send("$a", "on another", idle),
  { call: "mark" },
  send("$a", "end now", idle),
  send("$a", "hello", idle),
  send("$a", "break now", idle),
  { call: "catch up" },
  { call: "forget" },
  send("$a", "hello", idle),
  send("$a", "not signed in", "TURN_STATE_FAILED"),
  send("$a", "hello", idle),
  { call: "Claude/SetModel", with: { tabId: "$a", model: "opus" } },
  send("$a", "take long", working),
  { call: "Claude/SetModel", with: { tabId: "$a", model: "sonnet" } },
  { call: "Claude/SetPermissionMode", with: { tabId: "$a", mode: "acceptEdits" } },
  { call: "Claude/SetEffort", with: { tabId: "$a", effort: "max" } },
  { call: "Claude/Send", with: { tabId: "$a", text: "at once", priority: "PRIORITY_NOW" } },
  { call: "Claude/Rewind", with: { tabId: "$a", itemId: "none" } },
  { call: "Tabs/Close", with: { tabId: "$a", duringTurnConfirmed: true } },
];

/* A conversation over several lives, with its history from disk. */
const lives: readonly Call[] = [
  ...project,
  open("a", { labels: { source: "board" }, instructions: "Be short.", effort: "low" }),
  open("quiet"),
  send("$a", "look around", idle),
  { call: "Claude/Send", with: { tabId: "$a", text: "see this", images: [{ mediaType: "image/png", data: picture }], priority: "PRIORITY_NEXT" }, until: ["$a", idle] },
  send("$a", "edit it", idle),
  send("$a", "hello", idle),
  // A picture that no draft has any more is gone after the next start.
  { call: "Claude/SaveDraft", with: { tabId: "$quiet", draft: { text: "", images: [{ mediaType: "image/png", data: "aGVsbG8=" }] } }, keep: { dropped: "draft.images.0.key" } },
  { call: "Claude/SaveDraft", with: { tabId: "$quiet", draft: { text: "for later", images: [{ mediaType: "image/png", data: picture }] } }, keep: { picture: "draft.images.0.key" } },
  { call: "stop" },
  { call: "start" },
  { call: "Workspace/Get" },
  { call: "Claude/ReadImage", with: { key: "$picture" } },
  { call: "Claude/ReadImage", with: { key: "$dropped" } },
  history("$a"),
  history("$a", { paged: true, brief: true }),
  { call: "Claude/Prompts", with: { tabId: "$a" } },
  { call: "Claude/Search", with: { query: "LOOK" } },
  { call: "Claude/ListSessions", with: { projectId: "$project" } },
  { call: "Claude/ListSessions", with: { projectId: "none" } },
  send("$a", "ask another", idle),
  history("$a"),
  { call: "back", with: { tabId: "$a", text: "edit it" }, until: ["$a", "reset"] },
  history("$a"),
  send("$a", "and on", idle),
  { call: "back", with: { tabId: "$a", text: "look around" }, until: ["$a", "reset"] },
  history("$a"),
  { call: "Claude/ListSessions", with: { projectId: "$project" }, keep: { old: "sessions.0.sessionId" } },
  { call: "Tabs/Open", with: { projectId: "$project", attachClaude: { sessionId: "$old" }, placement: { offscreen: {} } }, keep: { taken: "tabId" } },
  history("$taken"),
  send("$taken", "hello", idle),
  { call: "stop" },
  { call: "start" },
  { call: "Workspace/Get" },
  history("$taken"),
  send("$taken", "hello", idle),
  { call: "Workspace/ReportView", with: { windowFocused: true, shownTabIds: ["$a"] } },
  { call: "Tabs/Close", with: { tabId: "$a" } },
];

/* A deskd that is stopped in the middle of a turn, and while a question waits. */
const cut: readonly Call[] = [
  ...project,
  open("a"),
  open("b"),
  open("c"),
  send("$a", "hello", idle),
  send("$b", "make a file", waiting),
  // Its first turn ends, and the second, which was queued, runs at the stop.
  send("$c", "take a moment", working),
  { call: "Claude/Send", with: { tabId: "$c", text: "take longer", priority: "PRIORITY_NEXT" } },
  { call: "rest", with: { ms: 3500 } },
  send("$a", "take a moment", working),
  { call: "stop" },
  { call: "start" },
  { call: "Workspace/Get" },
  { call: "Claude/Answer", with: { tabId: "$b", requestId: "$question", allow: {} } },
  { call: "rest", with: { ms: 7000 } },
  history("$a"),
  history("$b"),
  history("$c"),
];

const agentTab = (name: string, agentId: string, more: object = {}): Call => ({ call: "Tabs/Open", with: { projectId: "$project", newAgent: { agentId }, placement: alone, ...more }, keep: { [name]: "tabId" } });

/* Agents of other makers, by the fake one of the old backend's own tests. */
const agents: readonly Call[] = [
  ...project,
  agentTab("turn", "turn", { instructions: "Be short." }),
  history("$turn"),
  send("$turn", "look", idle),
  history("$turn"),
  { call: "Claude/ListModels", with: { tabId: "$turn" } },
  { call: "Claude/SetModel", with: { tabId: "$turn", model: "other/model" } },
  { call: "Claude/SetEffort", with: { tabId: "$turn", effort: "high" } },
  { call: "Claude/Rewind", with: { tabId: "$turn", itemId: "none" } },
  { call: "Claude/ReconnectMcp", with: { tabId: "$turn", name: "x" } },
  { call: "Claude/ReadRunOutput", with: { tabId: "$turn", runId: "x" } },
  { call: "Claude/StopRun", with: { tabId: "$turn", runId: "x" } },
  agentTab("permission", "permission"),
  send("$permission", "clean up", waiting),
  { call: "Claude/Answer", with: { tabId: "$permission", requestId: "$question", allow: {} }, until: ["$permission", idle] },
  send("$permission", "clean up", waiting),
  { call: "Claude/Answer", with: { tabId: "$permission", requestId: "$question", deny: { message: "Not now" } }, until: ["$permission", idle] },
  { call: "Claude/SetPermissionMode", with: { tabId: "$permission", mode: "auto" } },
  send("$permission", "clean up again", idle),
  { call: "Claude/SetPermissionMode", with: { tabId: "$permission", mode: "plan" } },
  agentTab("folder", "folder", { permissionMode: "auto" }),
  send("$folder", "what day is it", idle),
  agentTab("live", "live"),
  send("$live", "say", idle),
  { call: "Claude/ListModels", with: { tabId: "$live" } },
  { call: "Claude/SetModel", with: { tabId: "$live", model: "small" } },
  { call: "Claude/SetEffort", with: { tabId: "$live", effort: "low" } },
  { call: "Claude/SetEffort", with: { tabId: "$live", effort: "odd" } },
  send("$live", "say", idle),
  agentTab("kiro", "kiro", { permissionMode: "bypassPermissions", model: "claude-opus-5.5" }),
  send("$kiro", "say", idle),
  { call: "Claude/SetEffort", with: { tabId: "$kiro", effort: "max" } },
  send("$kiro", "say", idle),
  agentTab("cancel", "cancel"),
  send("$cancel", "go", working),
  { call: "Claude/Send", with: { tabId: "$cancel", text: "next", priority: "PRIORITY_NEXT" }, keep: { queued: "queuedId" } },
  { call: "Claude/EditQueued", with: { tabId: "$cancel", queuedId: "$queued", text: "after" } },
  { call: "Claude/Interrupt", with: { tabId: "$cancel" }, until: ["$cancel", idle] },
  { call: "Claude/DropQueued", with: { tabId: "$cancel", queuedId: "$queued" } },
  agentTab("auth", "auth"),
  { call: "Claude/Send", with: { tabId: "$auth", text: "hello" } },
  agentTab("env", "env"),
  send("$env", "which", idle),
  { call: "stop" },
  { call: "start" },
  { call: "Workspace/Get" },
  history("$turn"),
  history("$permission"),
  history("$live"),
  { call: "Claude/Search", with: { query: "clean" } },
  send("$turn", "look again", idle),
  send("$live", "say", idle),
  send("$kiro", "say", idle),
  history("$kiro"),
  { call: "Tabs/Close", with: { tabId: "$turn" } },
];

/* Sessions that nobody asks anything for a while, which is short here. */
const rest: readonly Call[] = [
  ...project,
  open("plain"),
  open("timer"),
  open("talker"),
  open("behind"),
  open("cut"),
  send("$plain", "look around", idle),
  send("$timer", "remind me", idle),
  send("$talker", "tell the others", idle),
  send("$behind", "run behind", idle),
  send("$cut", "take long", working),
  { call: "Claude/Interrupt", with: { tabId: "$cut" }, until: ["$cut", idle] },
  { call: "rest", with: { ms: 10_000 } },
  { call: "running" },
  { call: "Workspace/Get" },
  // The next message finds the conversation whole.
  send("$plain", "and on", idle),
  history("$plain"),
  send("$timer", "forget it", idle),
  { call: "rest", with: { ms: 10_000 } },
  { call: "running" },
  { call: "stop" },
  { call: "start" },
  // Looked at, it is there again.
  { call: "Workspace/ReportView", with: { windowFocused: true, shownTabIds: ["$plain"] } },
  { call: "rest", with: { ms: 2000 } },
  { call: "running" },
  { call: "rest", with: { ms: 10_000 } },
  { call: "running" },
  history("$plain"),
  history("$timer"),
];

/* What the owner does when they install the other backend and go back. */
const handing: readonly Call[] = [
  ...project,
  open("a"),
  send("$a", "look around", idle),
  { call: "Tabs/Open", with: { projectId: "$project", newShell: { command: "" }, placement: alone }, keep: { s: "tabId" } },
  { call: "install" },
  { call: "Workspace/Get" },
  history("$a"),
  send("$a", "hello", idle),
  { call: "Claude/SaveDraft", with: { tabId: "$a", draft: { text: "not yet" } } },
  open("b", { model: "opus" }),
  send("$b", "make a file", waiting),
  { call: "Claude/Answer", with: { tabId: "$b", requestId: "$question", allow: {} }, until: ["$b", idle] },
  { call: "Claude/SetModel", with: { tabId: "$b", model: "claude-next-6" } },
  { call: "Workspace/ReportView", with: { windowFocused: true, shownTabIds: ["$a", "$b"] } },
  { call: "install" },
  { call: "Workspace/Get" },
  history("$a"),
  history("$b"),
  send("$a", "and on", idle),
  send("$b", "and on", idle),
  { call: "Claude/ListModels", with: { tabId: "$b" } },
  { call: "Tabs/Close", with: { tabId: "$s" } },
];

/* Random numbers that follow from a seed. */
const drawing = (seed: number): (<T>(from: readonly T[]) => T) => {
  let state = seed;
  return (from) => {
    state = (state + 0x6d_2b_79_f5) | 0;
    let mixed = Math.imul(state ^ (state >>> 15), 1 | state);
    mixed = (mixed + Math.imul(mixed ^ (mixed >>> 7), 61 | mixed)) ^ mixed;
    return from[((mixed ^ (mixed >>> 14)) >>> 0) % from.length] as (typeof from)[number];
  };
};

/* Any calls in any order, also those that make no sense. */
const random = (seed: number): readonly Call[] => {
  const draw = drawing(seed);
  const tabs = ["none"];
  const messages = Object.keys(turns).filter((text) => !["else", "past the limit", "not signed in", "take a moment", "take longer"].includes(text));
  const tab = (): string => draw(tabs);
  const calls: Call[] = [...project];
  for (let count = 0; count < 60; count += 1) {
    const placement = draw([{ alone: {} }, { offscreen: {} }, { beside: { tabId: tab(), edge: draw(["EDGE_RIGHT", "EDGE_BELOW", "EDGE_LEFT", "EDGE_ABOVE"]) } }]);
    const kind = draw(["open", "open", "send", "send", "send", "send", "send", "answer", "answer", "interrupt", "queue", "choose", "layout", "layout", "layout", "view", "read", "close", "labels", "draft", "shell", "life"]);
    if (kind === "open" && tabs.length < 6) {
      const name = `t${String(count)}`;
      calls.push(open(name, { placement, ...draw([{}, { model: "opus" }, { permissionMode: "plan" }, { labels: { source: "board", hidden: draw(["", "yes"]) } }, { prompt: "hello" }]) }));
      tabs.push(`$${name}`);
    } else if (kind === "send") {
      calls.push({ call: "Claude/Send", with: { tabId: tab(), text: draw(messages), priority: draw(["PRIORITY_NEXT", "PRIORITY_NEXT", "PRIORITY_NOW"]) }, keep: { queued: "queuedId" } });
    } else if (kind === "answer") {
      calls.push({ call: "Claude/Answer", with: { tabId: tab(), requestId: "$question", ...draw([{ allow: {} }, { deny: { message: "No" } }, { answers: { answers: { "Which colour?": "Red" } } }]) } });
    } else if (kind === "interrupt") {
      calls.push({ call: "Claude/Interrupt", with: { tabId: tab() } });
    } else if (kind === "queue") {
      calls.push(draw([{ call: "Claude/EditQueued", with: { tabId: tab(), queuedId: "$queued", text: "another" } }, { call: "Claude/DropQueued", with: { tabId: tab(), queuedId: "$queued" } }, { call: "Claude/ReorderQueued", with: { tabId: tab(), queuedIds: ["$queued"] } }]));
    } else if (kind === "choose") {
      calls.push(draw([{ call: "Claude/SetModel", with: { tabId: tab(), model: draw(["", "opus", "sonnet"]) } }, { call: "Claude/SetEffort", with: { tabId: tab(), effort: draw(["", "low", "max", "odd"]) } }, { call: "Claude/SetPermissionMode", with: { tabId: tab(), mode: draw(["default", "plan", "odd"]) } }]));
    } else if (kind === "layout") {
      calls.push(
        draw([
          { call: "Tabs/Focus", with: { tabId: tab() } },
          { call: "Tabs/Hide", with: { tabId: tab() } },
          { call: "Tabs/Zoom", with: { tabId: tab() } },
          { call: "Tabs/Unsplit", with: { tabId: tab() } },
          { call: "Tabs/SplitInto", with: { tabId: tab(), targetTabId: tab(), edge: draw(["EDGE_RIGHT", "EDGE_ABOVE"]) } },
          { call: "Tabs/Rename", with: { tabId: tab(), name: draw(["", "Mine"]) } },
          { call: "Workspace/ShowProject", with: { projectId: "$project" } },
          { call: "Workspace/HideProject", with: { projectId: "$project" } },
        ]),
      );
    } else if (kind === "view") {
      calls.push(draw([{ call: "Workspace/ReportView", with: { windowFocused: draw([true, false]), shownTabIds: [tab(), tab()] } }, { call: "Workspace/MarkSeen", with: { tabIds: [tab()] } }, { call: "Workspace/ShowNextNeedingYou" }]));
    } else if (kind === "read") {
      calls.push(draw([history(tab()), history(tab(), { paged: true }), { call: "Claude/Prompts", with: { tabId: tab() } }, { call: "Claude/Search", with: { query: draw(["o", "made", "Good"]) } }, { call: "Workspace/Get" }, { call: "Claude/ListModels", with: { tabId: tab() } }, { call: "Status/GetStatus" }]));
    } else if (kind === "close") {
      calls.push({ call: "Tabs/Close", with: { tabId: tab(), duringTurnConfirmed: draw([true, false]) } });
    } else if (kind === "labels") {
      calls.push({ call: "Tabs/SetLabels", with: { tabId: tab(), labels: draw([{ stage: "done" }, { stage: "" }, { hidden: "yes" }]) } });
    } else if (kind === "draft") {
      calls.push({ call: "Claude/SaveDraft", with: { tabId: tab(), draft: { text: draw(["", "later"]) } } });
    } else if (kind === "shell") {
      calls.push({ call: "Shell/Read", with: { tabId: tab() } });
    } else if (kind === "life") {
      calls.push(draw([{ call: "mark" }, { call: "catch up" }]));
    }
  }
  return calls;
};

const known: Readonly<Record<string, readonly Call[]>> = { day, kinds, lives, cut, rest, agents, handing };

/** The story of this name, or a random one: `random 7`. */
export const storyOf = (name: string): readonly Call[] => known[name] ?? random(Number(name.replace(/^random /u, "")));
