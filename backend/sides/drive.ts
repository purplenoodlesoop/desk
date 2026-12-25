/* Lives a story with one deskd and prints what it answered and told, with
   names in place of ids and times, so that two of them can be compared:
   `node drive.ts <story> <package>[,<package>…] > told.json`. Each `install`
   of the story goes on to the next package. The deskd gets a folder, a home and
   a PATH of its own, and the processes that hold its shells and its sessions are
   started here, so that nothing of it stays. */
import { spawn } from "node:child_process";
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, realpathSync, renameSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { request, type ClientRequest, type IncomingMessage } from "node:http";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { storyOf } from "./story.ts";

const [, , story = "", packages = ""] = process.argv;
const lives = packages.split(",");
const base = realpathSync(mkdtempSync(join(tmpdir(), "sides-")));
const home = join(base, "desk");
const work = join(base, "work");
const bin = join(base, "bin");
const installed = join(base, "installed");
for (const folder of [work, bin]) {
  mkdirSync(folder);
}
mkdirSync(home, { mode: 0o700 });

const script = (name: string, text: string): void => {
  writeFileSync(join(bin, name), `#!/bin/sh\n${text}\n`);
  chmodSync(join(bin, name), 0o755);
};
script("claude", `exec ${process.execPath} ${fileURLToPath(new URL("claude.ts", import.meta.url))} "$@"`);
/* A login shell without the machine's own profile, whatever that puts in PATH.
   Where there is none it is the shell itself, so that a command which is over
   before anybody looks has the same name as one that is seen. */
const hasProfile = existsSync("/etc/profile");
script("shell", 'while [ "$1" = -l ] || [ "$1" = -i ]; do shift; done\nexec /bin/sh "$@"');

const env = {
  HOME: base,
  SHELL: hasProfile ? join(bin, "shell") : "/bin/sh",
  PATH: `${bin}:/usr/bin:/bin:${process.env["DRIVE_PATH"] ?? ""}`,
  TMPDIR: base,
  DESK_HOME: home,
  DESK_SHELLS: "unit",
  DESK_INSTALLED: installed,
  /* In place of an hour. */
  ...(story === "rest" ? { DESK_REST_AFTER: "3" } : {}),
  ...(process.env["DRIVE_CLAUDE_FOLDER"] === undefined ? {} : { DESK_CLAUDE_CONFIG_DIR: join(base, process.env["DRIVE_CLAUDE_FOLDER"]) }),
};

/* An agent for each scenario of the old backend's own fake one, which a judge
   reads where its tab is on auto. */
const agent = process.env["DRIVE_AGENT"];
if (agent !== undefined) {
  script("agent", `case "$*" in *--judge*) exec ${agent} judge;; *) exec ${agent} "$@";; esac`);
  const judge = { name: "Haiku", model: "small", effort: "low", args: ["--judge"] };
  const agents = ["turn", "permission", "live", "kiro", "lost", "cancel", "auth", "thrice", "folder", "prompt", "env"].map((id) => ({
    id,
    name: `Agent ${id}`,
    command: join(bin, "agent"),
    args: [id],
    signIn: "agent login",
    judge,
    ...(id === "live" ? { liveArgs: ["--live"], model: "big", effort: "high" } : {}),
    ...(id === "kiro" ? { modelFlag: "--model", effortFlag: "--effort", trustArgs: ["--trust"], effort: "high" } : {}),
  }));
  writeFileSync(join(home, "agents.json"), JSON.stringify({ agents }));
}

const log: string[] = [];
type Child = ReturnType<typeof spawn>;
const run = (program: string, args: readonly string[]): Child => {
  const child = spawn(program, [...args], { env, stdio: ["ignore", "ignore", "pipe"] });
  child.stderr?.on("data", (data: Buffer) => {
    log.push(data.toString());
  });
  return child;
};

const wait = (ms: number): Promise<void> =>
  new Promise((resolve) => {
    setTimeout(resolve, ms);
  });

const hasEnded = (child: Child): boolean => child.exitCode !== null || child.signalCode !== null;

const ended = async (child: Child, ms: number): Promise<boolean> => {
  for (let waited = 0; !hasEnded(child) && waited < ms; waited += 20) {
    await wait(20);
  }
  return hasEnded(child);
};

const end = async (child: Child): Promise<void> => {
  child.kill("SIGTERM");
  if (!(await ended(child, 8000))) {
    log.push(`${String(child.pid)} did not end\n`);
    child.kill("SIGKILL");
  }
};

const socketPath = join(home, "deskd-http.sock");

type Answer = { readonly status: number; readonly body: Record<string, unknown> };

const post = (method: string, body: object): Promise<Answer> =>
  new Promise((resolve, reject) => {
    const call = request({ socketPath, path: `/desk.v1.${method}`, method: "POST", headers: { "content-type": "application/json" } }, (response) => {
      let text = "";
      response.on("data", (data: Buffer) => {
        text += data.toString();
      });
      response.on("end", () => {
        resolve({ status: response.statusCode ?? 0, body: text === "" ? {} : JSON.parse(text) });
      });
    });
    call.on("error", reject);
    call.end(JSON.stringify(body));
  });

type Told = { readonly kind: string; readonly value: Record<string, unknown> };

const now = { told: Date.now(), sequence: "0", mark: "0", life: 0, from: 0 };
const turnOf = new Map<string, string>();
const sessionOf = new Map<string, string>();

/* Connect's streams have five bytes before each message. */
const listen = (after: string, hear: (event: Told, sequence: string) => void): ClientRequest => {
  const body = Buffer.from(JSON.stringify(after === "0" ? {} : { afterSequence: after }));
  const head = Buffer.alloc(5);
  head.writeUInt32BE(body.length, 1);
  const read = (response: IncomingMessage): void => {
    let rest = Buffer.alloc(0);
    response.on("data", (data: Buffer) => {
      rest = Buffer.concat([rest, data]);
      while (rest.length >= 5 && rest.length >= 5 + rest.readUInt32BE(1)) {
        const length = rest.readUInt32BE(1);
        const message = JSON.parse(rest.subarray(5, 5 + length).toString());
        rest = rest.subarray(5 + length);
        const { sequence, ...event } = message.event ?? {};
        for (const [kind, value] of Object.entries(event)) {
          hear({ kind, value: value as Record<string, unknown> }, String(sequence));
        }
      }
    });
    response.on("error", () => undefined);
  };
  const call = request({ socketPath, path: "/desk.v1.Events/Subscribe", method: "POST", headers: { "content-type": "application/connect+json", "connect-protocol-version": "1" } }, read);
  call.on("error", () => undefined);
  call.end(Buffer.concat([head, body]));
  return call;
};

const events: Told[] = [];
const hear = (event: Told, sequence: string): void => {
  events.push(event);
  now.told = Date.now();
  now.sequence = sequence;
  if (event.kind === "claudeState") {
    turnOf.set(String(event.value["tabId"]), String(event.value["turn"]));
    sessionOf.set(String(event.value["tabId"]), String(event.value["sessionId"]));
  }
};

const names = new Map<string, string>();
const known = new Map<string, string>([["work", work]]);

/* An id has a name by when it was seen first, and a time has none. */
const plain = (value: unknown): unknown => {
  if (typeof value === "string") {
    return value
      .replaceAll(base, "<base>")
      .replaceAll(/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/gu, (id) => {
        const name = names.get(id) ?? `id ${String(names.size + 1)}`;
        names.set(id, name);
        return name;
      })
      .replaceAll(/20[23]\d-\d\d-\d\dT[\d:.]+Z/gu, "<time>");
  }
  if (Array.isArray(value)) {
    return value.map(plain);
  }
  if (typeof value === "object" && value !== null) {
    return Object.fromEntries(
      Object.entries(value)
        .filter(([key]) => key !== "sequence")
        .toSorted(([one], [other]) => (one < other ? -1 : 1))
        .map(([key, each]) => [key, key === "workedMs" ? "<a while>" : plain(each)]),
    );
  }
  return value;
};

const filled = (value: unknown): unknown => {
  if (typeof value === "string" && value.startsWith("$")) {
    return known.get(value.slice(1)) ?? value;
  }
  if (Array.isArray(value)) {
    return value.map(filled);
  }
  return typeof value === "object" && value !== null ? Object.fromEntries(Object.entries(value).map(([key, each]) => [key, filled(each)])) : value;
};

const at = (value: unknown, path: string): unknown =>
  path.split(".").reduce<unknown>((each, key) => (typeof each === "object" && each !== null ? (each as Record<string, unknown>)[key] : undefined), value);

/* A session that starts and a turn that runs say nothing for a while. */
const quiet = async (): Promise<void> => {
  const isBusy = (): boolean => [...turnOf.values()].some((turn) => turn === "TURN_STATE_STARTING" || turn === "TURN_STATE_WORKING");
  /* An agent's words are kept a second after they came, and that is told. */
  const silence = story === "agents" ? 1300 : 400;
  while (Date.now() - now.told < (isBusy() ? 1500 : silence)) {
    await wait(50);
  }
};

/* The last state of each tab when it is news, and all other events in their
   order: how often a state is told depends on the moment, and once in a while it
   is told again as it was. */
const toldLast = new Map<string, string>();

const summary = (some: readonly Told[], isStart = false): unknown => {
  /* Whether the first workspace of a deskd that starts is told or only there to
     be read depends on the moment. The stories read it. */
  const last = new Map<string, unknown>();
  const others: Told[] = [];
  for (const { kind, value } of some) {
    if (isStart && kind === "workspace") {
      continue;
    }
    if (kind === "claudeState" || kind === "status" || kind === "workspace") {
      last.set(`${kind} ${String(value["tabId"] ?? "")}`, value);
      continue;
    }
    const before = others.at(-1);
    if (kind === "textDelta" && before?.kind === kind && before.value["itemId"] === value["itemId"]) {
      others[others.length - 1] = { kind, value: { ...value, text: `${String(before.value["text"])}${String(value["text"])}` } };
    } else if (kind === "shellOutput" && before?.kind === kind) {
      others[others.length - 1] = { kind, value: { ...value, data: Buffer.concat([Buffer.from(String(before.value["data"]), "base64"), Buffer.from(String(value["data"]), "base64")]).toString("base64") } };
    } else {
      others.push({ kind, value });
    }
  }
  return {
    others: others.map(({ kind, value }) => ({ [kind]: plain(value) })),
    last: Object.fromEntries([...last].toSorted(([one], [other]) => (one.split(" ")[0] ?? "").localeCompare(other.split(" ")[0] ?? "")).map(([key, value]) => [String(plain(key)), plain(value)] as const).filter(([key, value]) => {
        const isNews = toldLast.get(key) !== JSON.stringify(value);
        toldLast.set(key, JSON.stringify(value));
        return isNews;
      })),
  };
};

const untilTold = async (from: number, tab: string, state: string, begins: boolean): Promise<void> => {
  const until = Date.now() + 15_000;
  const isTold = (): boolean => {
    const some = events.slice(from).filter((event) => event.value["tabId"] === tab);
    if (state === "exited" || state === "reset") {
      return some.some((event) => event.kind === (state === "exited" ? "shellExited" : "historyReset"));
    }
    const states = some.filter((event) => event.kind === "claudeState").map((event) => event.value["turn"]);
    /* The turn of a message has to begin before it ends. */
    return (!begins || states.some((turn) => turn === "TURN_STATE_WORKING" || turn === "TURN_STATE_WAITING_FOR_YOU")) && states.at(-1) === state;
  };
  while (!isTold()) {
    if (Date.now() > until) {
      log.push(`waited in vain for ${tab} ${state}\n`);
      return;
    }
    await wait(20);
  }
};

const install = (life: number): void => {
  const next = `${installed}.next`;
  symlinkSync(lives[Math.min(life, lives.length - 1)] ?? "", next);
  renameSync(next, installed);
};

const begin = async (): Promise<Child> => {
  rmSync(socketPath, { force: true });
  const child = run(join(installed, "bin", "deskd"), []);
  for (let tries = 0; !existsSync(socketPath) && tries < 800; tries += 1) {
    await wait(50);
  }
  turnOf.clear();
  /* What the one before told at its end depends on the moment. */
  now.from = events.length;
  listen("0", hear);
  /* The sign-in, the agents and the limits are read soon after the start. */
  now.told = Date.now();
  await wait(2000);
  await quiet();
  return child;
};

const none: Answer = { status: 0, body: {} };

const special = async (step: ReturnType<typeof storyOf>[number], child: Child): Promise<{ readonly child: Child; readonly told?: unknown }> => {
  switch (step.call) {
    case "rest": {
      await wait(Number((step.with as { readonly ms: number }).ms));
      return { child };
    }
    case "running": {
      const folder = join(base, "running");
      const sessions = readdirSync(folder).map((pid) => readFileSync(join(folder, pid), "utf8"));
      const tabs = [...known].filter(([, tab]) => sessions.includes(sessionOf.get(tab) ?? "none")).map(([name]) => name);
      return { child, told: { running: tabs } };
    }
    case "stop": {
      await end(child);
      return { child };
    }
    case "start": {
      return { child: await begin() };
    }
    case "install": {
      const before = realpathSync(installed);
      now.life += 1;
      install(now.life);
      if (realpathSync(installed) === before) {
        await end(child);
      } else if (!(await ended(child, 45_000))) {
        log.push("it did not hand over\n");
        await end(child);
      }
      return { child: await begin() };
    }
    case "mark": {
      now.mark = now.sequence;
      return { child };
    }
    default: {
      const some: Told[] = [];
      const call = listen(step.call === "forget" ? "17" : now.mark, (event) => {
        some.push(event);
      });
      await wait(500);
      call.destroy();
      return { child, told: summary(some) };
    }
  }
};

/* Back to before the last message with this text. */
const back = async (tabId: string, text: string): Promise<Answer> => {
  const { body } = await post("Claude/History", { tabId });
  const item = (body["items"] as readonly Record<string, unknown>[]).findLast((each) => each["userText"] === text);
  return post("Claude/Rewind", { tabId, itemId: item?.["id"] ?? "none" });
};

install(0);
const holding = lives.find((life) => existsSync(join(life, "lib", "deskd", "sessions")));
const holders = [run(join(lives[0] ?? "", "bin", "desk-shells"), []), ...(holding === undefined ? [] : [run(join(holding, "bin", "desk-shells"), ["sessions"])])];
const told: unknown[] = [];
let child = await begin();
try {
  told.push({ start: summary(events, true) });
  for (const step of storyOf(story)) {
    const from = events.length;
    const input = filled(step.with ?? {}) as Record<string, string>;
    let answer: unknown = none;
    if (step.call === "back") {
      answer = await back(input["tabId"] ?? "", input["text"] ?? "");
    } else if (step.call.includes("/")) {
      answer = await post(step.call, input);
    } else {
      const done = await special(step, child);
      child = done.child;
      answer = done.told;
    }
    for (const [name, path] of Object.entries(step.keep ?? {})) {
      known.set(name, String(at((answer as Answer).body, path) ?? ""));
    }
    if (step.until !== undefined) {
      await untilTold(from, String(filled(step.until[0])), step.until[1], ["Claude/Send", "Tabs/Open"].includes(step.call));
    }
    now.told = Date.now();
    await quiet();
    /* The question that waits now, for the calls that answer it. */
    for (const event of events.slice(from)) {
      const item = event.value["item"] as Record<string, Record<string, unknown>> | undefined;
      const question = item?.["permission"] ?? item?.["question"] ?? item?.["plan"];
      if (question !== undefined && question["answered"] !== true) {
        known.set("question", String(question["requestId"]));
      }
    }
    told.push({ call: step.call, with: plain(input), answer: plain(answer), events: summary(events.slice(Math.max(from, now.from)), ["start", "install"].includes(step.call)) });
  }
} finally {
  await end(child);
  for (const holder of holders) {
    await end(holder);
  }
  if (process.env["DRIVE_LOG"] !== undefined) {
    writeFileSync(process.env["DRIVE_LOG"], `${log.join("")}\n`);
  }
  process.stdout.write(`${JSON.stringify(told, undefined, 1)}\n`);
  rmSync(base, { recursive: true, force: true });
}
process.exit(0);
