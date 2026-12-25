/* What is asked of both backends, one call after another, and what Claude Code
   says to each message. All of it is invented. */

export type Line = Readonly<Record<string, unknown>>;

export type Step = { readonly say: Line } | { readonly ask: Line } | { readonly rest: number };

const reply = (id: string, content: readonly object[]): Step => ({
  say: { type: "assistant", message: { id, type: "message", role: "assistant", model: "claude-opus-5-6", content, stop_reason: null, stop_sequence: null, usage: { input_tokens: 10, output_tokens: 5 } }, parent_tool_use_id: null },
});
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
  "take long": [reply("m9", [{ type: "text", text: "This takes a while." }]), { rest: 60_000 }],
  "near the limit": [
    { say: { type: "rate_limit_event", rate_limit_info: { status: "allowed_warning", rateLimitType: "seven_day", utilization: 0.9, resetsAt: 4_071_081_600 } } },
    reply("m10", [{ type: "text", text: "Nearly." }]),
  ],
  "past the limit": [
    { say: { type: "rate_limit_event", rate_limit_info: { status: "rejected", rateLimitType: "five_hour", utilization: 1, resetsAt: 4_070_926_800 } } },
    { rest: 60_000 },
  ],
  else: [reply("m0", [{ type: "text", text: "Yes." }])],
};

/** A call, or a rest of so many milliseconds. `$name` stands for what an
    earlier call called `name` gave. */
export type Call = {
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

export const calls: readonly Call[] = [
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
