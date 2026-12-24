import { Readable, Writable } from "node:stream";
import { setTimeout as delay } from "node:timers/promises";
import { agent, ndJsonStream, PROTOCOL_VERSION, RequestError, type AgentContext, type ContentBlock, type SessionConfigOption, type SessionUpdate } from "@agentclientprotocol/sdk";

/* `late-…`: its models are not known yet when the first session opens. */
const [, late, scenario] = /^(late-)?(.*)$/u.exec(process.argv[2] ?? "turn") ?? ["", undefined, "turn"];

const opened = { sessions: 0 };

const sessionId = "fake-session";

const model = scenario === "anthropic" ? "anthropic/claude-sonnet-4" : "abliteration/abliterated-model";

const configOptions = [
  {
    id: "model",
    name: "Model",
    category: "model",
    type: "select" as const,
    currentValue: model,
    options: [
      { value: model, name: model },
      { value: "other/model", name: "Other / Model" },
    ],
  },
];

/* An agent that switches model and effort while it runs, as Kiro's newer
   engine: each model has its own efforts, and "auto" has none. */
const live = { model: "auto", effort: "medium" };

const levels = ["low", "medium", "high"];

const liveOptions = (): SessionConfigOption[] => [
  {
    id: "model",
    name: "Model",
    category: "model",
    type: "select",
    currentValue: live.model,
    options: [
      { value: "auto", name: "auto", _meta: { kiro: { hasEffort: false } } },
      { value: "big", name: "big", _meta: { kiro: { hasEffort: true, effortLevels: levels } } },
      { value: "small", name: "small", _meta: { kiro: { hasEffort: true, effortLevels: levels } } },
    ],
  },
  ...(live.model === "auto"
    ? []
    : [
        {
          id: "effortLevel",
          name: "Effort",
          category: "thought_level",
          type: "select" as const,
          currentValue: live.effort,
          options: levels.map((level) => ({ value: level, name: level })),
        },
      ]),
];

const cancelled: { resolve: () => void } = { resolve: () => undefined };

const say = (client: AgentContext, update: SessionUpdate): Promise<void> => client.notify("session/update", { sessionId, update });

const text = (value: string): SessionUpdate => ({ sessionUpdate: "agent_message_chunk", content: { type: "text", text: value } });

const askAndSay = async (client: AgentContext, toolCallId: string, command = "rm -rf build", file?: string): Promise<"end_turn"> => {
  await say(client, { sessionUpdate: "tool_call", toolCallId, title: command, kind: "execute", status: "pending" });
  const answer = await client.request("session/request_permission", {
    sessionId,
    toolCall: { toolCallId, title: command },
    _meta: { kiro: { toolId: "run_command", command, consent: { capability: file === undefined ? "shell" : "fs_read", resource: file ?? command, askType: "implicit", workspaceRoot: "/p" } } },
    options: [
      { optionId: "yes", name: "Allow", kind: "allow_once" },
      { optionId: "no", name: "Reject", kind: "reject_once" },
      ...(toolCallId.startsWith("hook-ask-") ? [] : [{ optionId: "always", name: "Always", kind: "allow_always" as const }]),
    ],
  });
  const { _meta: meta } = answer;
  await say(client, text(answer.outcome.outcome === "selected" ? `chose ${answer.outcome.optionId}${meta === undefined ? "" : ` ${JSON.stringify(meta)}`}` : "cancelled"));
  return "end_turn";
};

const scenarios: Readonly<Record<string, (client: AgentContext, prompt: readonly ContentBlock[]) => Promise<"end_turn" | "cancelled">>> = {
  turn: async (client) => {
    await say(client, { sessionUpdate: "agent_thought_chunk", content: { type: "text", text: "Looking at the files" } });
    await say(client, { sessionUpdate: "tool_call", toolCallId: "call-1", title: "ls src", kind: "execute", status: "pending", rawInput: { command: "ls src" } });
    await say(client, {
      sessionUpdate: "tool_call_update",
      toolCallId: "call-1",
      status: "completed",
      content: [{ type: "content", content: { type: "text", text: "main.ts" } }],
    });
    await say(client, {
      sessionUpdate: "plan",
      entries: [
        { content: "Read main.ts", priority: "high", status: "completed" },
        { content: "Answer", priority: "medium", status: "in_progress" },
      ],
    });
    await say(client, text("There is "));
    await say(client, text("one file."));
    return "end_turn";
  },
  permission: (client) => askAndSay(client, "call-2"),
  /* As Kiro when a guard's hook wants a person to decide. */
  guard: (client) => askAndSay(client, "hook-ask-1"),
  thrice: async (client) => {
    await askAndSay(client, "call-8");
    await askAndSay(client, "call-9");
    return askAndSay(client, "call-10");
  },
  file: (client, prompt) => askAndSay(client, "call-5", "Read File", prompt.flatMap((block) => (block.type === "text" ? [block.text] : [])).join("")),
  /* As Kiro: first the command, then the folder it runs in. */
  folder: async (client) => {
    await askAndSay(client, "call-6", "date");
    await askAndSay(client, "call-6", "List Directory", ".");
    return askAndSay(client, "call-7", "List Directory", ".");
  },
  cancel: async (client) => {
    await say(client, text("working"));
    await new Promise<void>((resolve) => {
      cancelled.resolve = resolve;
    });
    return "cancelled";
  },
  /* The arguments deskd started the agent with, after the scenario's own. */
  args: async (client) => {
    await say(client, text(JSON.stringify(process.argv.slice(3))));
    return "end_turn";
  },
  /* As Kiro: its effort is an argument, and it tells of it beside the protocol. */
  kiro: async (client) => {
    const effort = process.argv[process.argv.indexOf("--effort") + 1] ?? "";
    await client.notify("_kiro.dev/metadata", { sessionId, reasoning: { support: "alwaysOn", effort, effortLevels: ["low", "high", "max"] } });
    await delay(150);
    await say(client, text(`${JSON.stringify(process.argv.slice(3))};`));
    return "end_turn";
  },
  lost: async (client) => {
    await say(client, text(JSON.stringify(process.argv.slice(3))));
    return "end_turn";
  },
  live: async (client) => {
    await say(client, text(`${process.argv.slice(3).join(" ")} ${live.model} ${live.effort};`));
    return "end_turn";
  },
  /* The model that reads another agent's actions. */
  judge: async (client, prompt) => {
    const asked = prompt.flatMap((block) => (block.type === "text" ? [block.text] : [])).join("");
    const input = asked.split("The action, run_command:\n")[1] ?? "";
    if (input.startsWith("stops the process")) {
      process.exit(1);
    }
    if (input.startsWith("never answers")) {
      await Promise.withResolvers<never>().promise;
    }
    if (input.startsWith("asks for a tool")) {
      return askAndSay(client, "call-3");
    }
    if (input.startsWith("date")) {
      await say(client, text("ALLOW: only reads"));
      await say(client, text(" the clock"));
      return "end_turn";
    }
    await say(client, text(input.startsWith("rambles") ? "Well. ALLOW: x" : "ASK: deletes files"));
    return "end_turn";
  },
  /* The text blocks of each prompt, as the agent received them. */
  prompt: async (client, prompt) => {
    await say(client, text(JSON.stringify(prompt.flatMap((block) => (block.type === "text" ? [block.text] : [])))));
    return "end_turn";
  },
  env: async (client) => {
    const names = Object.keys(process.env).filter((name) => /ANTHROPIC|CLAUDE/u.test(name));
    await say(client, text(JSON.stringify(names)));
    return "end_turn";
  },
};

const legacyModels = (): { readonly configOptions: null; readonly models: unknown } => ({
  configOptions: null,
  models: {
    currentModelId: process.argv.includes("--model") ? process.argv[process.argv.indexOf("--model") + 1] : "claude-opus-5.5",
    availableModels: [
      { modelId: "auto", name: "auto" },
      { modelId: "claude-opus-5.5", name: "claude-opus-5.5" },
    ],
  },
});

const respond = scenarios[scenario] ?? scenarios["turn"];

agent({ name: "fake" })
  .onRequest("initialize", () => ({
    protocolVersion: PROTOCOL_VERSION,
    agentCapabilities: { loadSession: scenario === "kiro" || scenario === "lost" || scenario === "live", promptCapabilities: { image: true } },
    authMethods: [{ id: "login", name: "Log in" }],
  }))
  .onRequest("session/new", ({ client }) => {
    opened.sessions += 1;
    if (scenario === "auth") {
      throw RequestError.authRequired();
    }
    if (late !== undefined && opened.sessions === 1) {
      setTimeout(() => {
        say(client, { sessionUpdate: "config_option_update", configOptions: liveOptions() }).catch(() => undefined);
      }, 100);
      return { sessionId, configOptions: [] };
    }
    /* An agent that reports its model the older way, as Kiro does. */
    if (scenario === "live" || scenario === "judge") {
      return { sessionId, configOptions: liveOptions() };
    }
    if (scenario === "legacy" || scenario === "kiro") {
      return { sessionId, ...legacyModels() };
    }
    return { sessionId, configOptions };
  })
  .onRequest("session/load", () => {
    if (scenario === "lost") {
      throw RequestError.internalError("Session not found");
    }
    return scenario === "live" ? { configOptions: liveOptions() } : legacyModels();
  })
  .onRequest("session/delete", () => ({}))
  .onRequest("session/set_config_option", ({ params }) => {
    if (params.configId === "model") {
      live.model = String(params.value);
      live.effort = "medium";
    } else {
      live.effort = String(params.value);
    }
    return { configOptions: liveOptions() };
  })
  .onRequest("session/prompt", async ({ client, params }) => ({
    stopReason: respond === undefined ? "end_turn" : await respond(client, params.prompt),
  }))
  .onNotification("session/cancel", () => {
    cancelled.resolve();
  })
  .connect(ndJsonStream(Writable.toWeb(process.stdout), Readable.toWeb(process.stdin)));
