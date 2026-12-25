/* A stand-in for the installed Claude Code, for both backends: it speaks its
   stream-json, and plays for each message what the story has for it. Every
   word in it is invented. */
import { appendFileSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { randomUUID } from "node:crypto";
import { dirname, join } from "node:path";
import { createInterface } from "node:readline";
import { turns, type Line } from "./story.ts";

const args = process.argv.slice(2);

const status = { loggedIn: true, authMethod: "claude.ai", apiProvider: "firstParty", subscriptionType: "max", loginExpiresAt: "2099-01-10T10:26:25+02:00" };

if (args[0] === "auth") {
  process.stdout.write(`${JSON.stringify(status)}\n`);
  process.exit(0);
}
if (args[0] === "--version") {
  process.stdout.write("2.1.0 (Claude Code)\n");
  process.exit(0);
}

const after = (flag: string): string | undefined => {
  const at = args.indexOf(flag);
  return at === -1 ? args.find((arg) => arg.startsWith(`${flag}=`))?.slice(flag.length + 1) : args[at + 1];
};

const session = after("--resume") ?? after("--session-id") ?? randomUUID();
const self = { model: after("--model") ?? "claude-opus-5-6", mode: after("--permission-mode") ?? "default", interrupted: false, asked: "" };
/* What the end of a turn tells: the timers of the session, what runs behind. */
const pause = { hook: "", crons: 0, tasks: [] as { readonly task_id: string }[] };
const answers = new Map<string, (answer: unknown) => void>();
/* The questions that have no answer yet, as they were asked. */
const open = new Map<string, object>();

const write = (line: object): void => {
  process.stdout.write(`${JSON.stringify(line)}\n`);
};

/* Claude Code keeps each conversation in a file of its own. */
const file = join(process.env["CLAUDE_CONFIG_DIR"] ?? join(process.env["HOME"] ?? "", ".claude"), "projects", process.cwd().replaceAll(/[^a-zA-Z0-9]/gu, "-"), `${session}.jsonl`);
/* Who runs now, for the driver to see. */
const here = join(process.env["HOME"] ?? "", "running", String(process.pid));
mkdirSync(dirname(here), { recursive: true });
writeFileSync(here, session);
process.on("exit", () => {
  rmSync(here, { force: true });
});
for (const signal of ["SIGTERM", "SIGINT", "SIGHUP"] as const) {
  process.on(signal, () => {
    process.exit(0);
  });
}

const before = ((): string | null => {
  try {
    /* A title has no uuid. */
    const lines = readFileSync(file, "utf8").trim().split("\n").map((line) => JSON.parse(line));
    return lines.findLast((line) => line.uuid !== undefined && line.parentUuid !== undefined)?.uuid ?? null;
  } catch {
    return null;
  }
})();
const kept = { last: before };
const keep = (line: Record<string, unknown>): void => {
  mkdirSync(dirname(file), { recursive: true });
  const whole = { parentUuid: kept.last, isSidechain: false, userType: "external", cwd: process.cwd(), sessionId: session, version: "2.1.0", gitBranch: "", timestamp: new Date().toISOString(), ...line };
  appendFileSync(file, `${JSON.stringify(whole)}\n`);
  kept.last = String(line["uuid"]);
};

/* The whole id, whatever the model was chosen by. */
const running = (): string => ({ opus: "claude-opus-5-6", sonnet: "claude-sonnet-5-6" })[self.model] ?? self.model;

const said = (line: Line): void => {
  const whole: Record<string, unknown> = { ...line, session_id: session, uuid: randomUUID() };
  const message = line["message"] as { readonly model?: string } | undefined;
  if (message?.model === "running") {
    whole["message"] = { ...message, model: running() };
  }
  /* A subagent's words are in a file of their own. */
  if ((line["type"] === "assistant" || line["type"] === "user") && line["parent_tool_use_id"] === null) {
    keep({ type: line["type"], message: whole["message"], uuid: whole["uuid"], ...(line["tool_use_result"] === undefined ? {} : { toolUseResult: line["tool_use_result"] }) });
  }
  write(whole);
};

/* The turn does not end before the hook is answered. */
const stopping = async (): Promise<void> => {
  if (pause.hook === "") {
    return;
  }
  const id = randomUUID();
  const answered = new Promise((resolve) => {
    answers.set(id, resolve);
  });
  const input = {
    hook_event_name: "Stop",
    stop_hook_active: false,
    effort: { level: "high" },
    session_crons: Array.from({ length: pause.crons }, (_, at) => ({ id: `cron-${String(at)}`, schedule: "0 9 * * *", recurring: true, prompt: "go on" })),
    background_tasks: pause.tasks.map((task) => ({ id: task.task_id, type: "shell", status: "running", description: "" })),
  };
  write({ type: "control_request", request_id: id, request: { subtype: "hook_callback", callback_id: pause.hook, input } });
  await answered;
};

const begin = (): void => {
  said({
    type: "system",
    subtype: "init",
    apiKeySource: "none",
    model: running(),
    permissionMode: self.mode,
    slash_commands: ["compact", "cost"],
    mcp_servers: [],
    tools: ["Bash", "Read"],
    cwd: process.cwd(),
    claude_code_version: "2.1.0",
    output_style: "default",
    skills: [],
    plugins: [],
    agents: [],
  });
};

const ask = (question: Line): Promise<unknown> => {
  const id = randomUUID();
  self.asked = id;
  const answered = new Promise((resolve) => {
    answers.set(id, resolve);
  });
  open.set(id, { type: "control_request", request_id: id, request: { subtype: "can_use_tool", ...question } });
  write(open.get(id) ?? {});
  return answered;
};

const play = async (message: { readonly uuid?: string; readonly message: { readonly content: unknown } }): Promise<void> => {
  const { content } = message.message;
  const text = typeof content === "string" ? content : (content as readonly { readonly type: string; readonly text?: string }[]).map((block) => block.text ?? "").join("");
  keep({ type: "user", message: { role: "user", content }, uuid: message.uuid ?? randomUUID() });
  self.interrupted = false;
  begin();
  /* No turn takes less than a millisecond: whether it took any time decides
     whether a line says how long. */
  await new Promise((resolve) => {
    setTimeout(resolve, 5);
  });
  for (const step of turns[text] ?? turns["else"] ?? []) {
    if (self.interrupted) {
      break;
    }
    if ("ask" in step) {
      const answer = ask(step.ask);
      if (step.withdrawn === true) {
        await new Promise((resolve) => {
          setTimeout(resolve, 300);
        });
        write({ type: "control_cancel_request", request_id: self.asked });
        answers.delete(self.asked);
        open.delete(self.asked);
      } else {
        const given = (await answer) as { readonly behavior?: string; readonly message?: string } | undefined;
        if (given?.behavior === "deny") {
          said({ type: "user", message: { role: "user", content: [{ type: "tool_result", tool_use_id: step.ask["tool_use_id"], content: given.message ?? "", is_error: true }] }, parent_tool_use_id: null });
          break;
        }
      }
    } else if ("end" in step) {
      process.exit(step.end);
    } else if ("write" in step) {
      writeFileSync(join(process.env["HOME"] ?? "", step.write), step.text);
    } else if ("rest" in step) {
      for (let waited = 0; waited < step.rest && !self.interrupted; waited += 10) {
        await new Promise((resolve) => {
          setTimeout(resolve, 10);
        });
      }
    } else if ("timers" in step) {
      pause.crons = step.timers;
    } else {
      if (step.say["subtype"] === "background_tasks_changed") {
        pause.tasks = step.say["tasks"] as typeof pause.tasks;
      }
      said(JSON.parse(JSON.stringify(step.say).replaceAll("$home", process.env["HOME"] ?? "")));
    }
  }
  if (self.interrupted) {
    said({ type: "user", message: { role: "user", content: [{ type: "text", text: "[Request interrupted by user]" }] }, parent_tool_use_id: null });
    said({ type: "result", subtype: "error_during_execution", is_error: true, duration_ms: 1, duration_api_ms: 1, num_turns: 1, total_cost_usd: 0.5, usage: {}, modelUsage: {}, permission_denials: [], errors: [], queued_turn_count: 0 });
    return;
  }
  await stopping();
  const last = turns[text]?.at(-1);
  if (last !== undefined && "say" in last && last.say["type"] === "result") {
    return;
  }
  said({ type: "result", subtype: "success", is_error: false, result: "", duration_ms: 1, duration_api_ms: 1, num_turns: 1, total_cost_usd: 0.5, usage: {}, modelUsage: {}, permission_denials: [], queued_turn_count: 0 });
};

const control = (request: { readonly subtype: string; readonly model?: string; readonly mode?: string; readonly hooks?: { readonly Stop?: readonly { readonly hookCallbackIds?: readonly string[] }[] } }): unknown => {
  switch (request.subtype) {
    case "initialize": {
      pause.hook = request.hooks?.Stop?.[0]?.hookCallbackIds?.[0] ?? "";
      return {
        commands: [{ name: "compact", description: "", argumentHint: "" }],
        agents: [],
        output_style: "default",
        available_output_styles: ["default"],
        models: [{ value: "opus", displayName: "Opus", description: "The large one", supportedEffortLevels: ["low", "high"] }],
        account: { email: "someone@example.com", subscriptionType: "max", apiProvider: "firstParty", apiKeySource: "none" },
        pid: process.pid,
        settings_applied: true,
      };
    }
    case "set_permission_mode": {
      self.mode = request.mode ?? self.mode;
      return { mode: self.mode };
    }
    case "set_model": {
      self.model = request.model ?? "claude-opus-5-6";
      return {};
    }
    case "get_context_usage": {
      return { totalTokens: 1234, maxTokens: 200_000, rawMaxTokens: 200_000, percentage: 1, model: running(), categories: [] };
    }
    case "mcp_status": {
      return { mcpServers: [{ name: "board", status: "connected" }, { name: "mail", status: "needs-auth" }] };
    }
    case "get_usage": {
      return { subscription_type: "max", rate_limits_available: true, rate_limits: { five_hour: { utilization: 20, resets_at: "2099-01-01T05:00:00Z" }, seven_day: { utilization: 40, resets_at: "2099-01-05T00:00:00Z" } } };
    }
    case "interrupt": {
      self.interrupted = true;
      /* A question that waits is taken back with the turn. */
      for (const [id, resolve] of answers) {
        write({ type: "control_cancel_request", request_id: id });
        resolve(undefined);
      }
      answers.clear();
      open.clear();
      return {};
    }
    default: {
      return {};
    }
  }
};

const work = { last: Promise.resolve() };

createInterface({ input: process.stdin })
  .on("line", (text) => {
    if (text.trim() === "") {
      return;
    }
    const line = JSON.parse(text);
    if (line.type === "control_request") {
      write({ type: "control_response", response: { subtype: "success", request_id: line.request_id, response: control(line.request), pending_permission_requests: [...open.values()] } });
    } else if (line.type === "control_response") {
      answers.get(line.response.request_id)?.(line.response.response);
      answers.delete(line.response.request_id);
      open.delete(line.response.request_id);
    } else if (line.type === "user") {
      work.last = work.last.then(() => play(line));
    }
  })
  .on("close", () => {
    process.exit(0);
  });
