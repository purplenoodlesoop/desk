/* Lives the story with one deskd and prints what it answered and told, with
   names in place of ids and times, so that two of them can be compared:
   `node drive.ts <package> [sessions] > told.json`. The deskd gets a folder, a
   home and a PATH of its own, and the processes that hold its shells (and with
   `sessions` its sessions) are started here, so that nothing of it stays. */
import { spawn } from "node:child_process";
import { chmodSync, existsSync, mkdirSync, mkdtempSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { request } from "node:http";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { calls } from "./story.ts";

const [, , backend = "", sessions] = process.argv;
const base = realpathSync(mkdtempSync(join(tmpdir(), "sides-")));
const home = join(base, "desk");
const work = join(base, "work");
const bin = join(base, "bin");
for (const folder of [work, bin, join(base, "claude")]) {
  mkdirSync(folder, { recursive: true });
}
writeFileSync(join(bin, "claude"), `#!/bin/sh\nexec ${process.execPath} ${fileURLToPath(new URL("claude.ts", import.meta.url))} "$@"\n`);
chmodSync(join(bin, "claude"), 0o755);
/* A login shell without the machine's own profile, whatever that puts in PATH. */
writeFileSync(join(bin, "shell"), `#!/bin/sh\nwhile [ "$1" = -l ] || [ "$1" = -i ]; do shift; done\nexec /bin/sh "$@"\n`);
chmodSync(join(bin, "shell"), 0o755);

const env = {
  HOME: base,
  SHELL: join(bin, "shell"),
  PATH: `${bin}:/usr/bin:/bin:${process.env["DRIVE_PATH"] ?? ""}`,
  TMPDIR: base,
  DESK_HOME: home,
  DESK_CLAUDE_CONFIG_DIR: join(base, "claude"),
  DESK_SHELLS: "unit",
};

const log: string[] = [];
const run = (program: string, args: readonly string[]): ReturnType<typeof spawn> => {
  const child = spawn(join(backend, "bin", program), [...args], { env, stdio: ["ignore", "ignore", "pipe"] });
  child.stderr?.on("data", (data: Buffer) => {
    log.push(data.toString());
  });
  return child;
};
mkdirSync(home, { mode: 0o700 });
const holders = [run("desk-shells", []), ...(sessions === "sessions" ? [run("desk-shells", ["sessions"])] : [])];
const child = run("deskd", []);

const ended = (one: ReturnType<typeof spawn>): Promise<void> =>
  new Promise((resolve) => {
    if (one.exitCode !== null || one.signalCode !== null) {
      resolve();
      return;
    }
    one.on("exit", () => {
      resolve();
    });
    one.kill("SIGTERM");
    setTimeout(() => {
      one.kill("SIGKILL");
    }, 8000).unref();
  });

const wait = (ms: number): Promise<void> =>
  new Promise((resolve) => {
    setTimeout(resolve, ms);
  });

const socketPath = join(home, "deskd-http.sock");

const post = (method: string, body: object): Promise<{ readonly status: number; readonly body: Record<string, unknown> }> =>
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
const events: Told[] = [];
let lastAt = Date.now();

/* Connect's streams have five bytes before each message. */
const listen = (): void => {
  const body = Buffer.from("{}");
  const head = Buffer.alloc(5);
  head.writeUInt32BE(body.length, 1);
  const call = request({ socketPath, path: "/desk.v1.Events/Subscribe", method: "POST", headers: { "content-type": "application/connect+json", "connect-protocol-version": "1" } }, (response) => {
    let rest = Buffer.alloc(0);
    response.on("data", (data: Buffer) => {
      rest = Buffer.concat([rest, data]);
      while (rest.length >= 5 && rest.length >= 5 + rest.readUInt32BE(1)) {
        const length = rest.readUInt32BE(1);
        const message = JSON.parse(rest.subarray(5, 5 + length).toString());
        rest = rest.subarray(5 + length);
        const { sequence: _, ...event } = message.event ?? {};
        for (const [kind, value] of Object.entries(event)) {
          events.push({ kind, value: value as Record<string, unknown> });
          lastAt = Date.now();
        }
      }
    });
    response.on("error", () => undefined);
  });
  call.on("error", () => undefined);
  call.end(Buffer.concat([head, body]));
};

const names = new Map<string, string>();
const known = new Map<string, string>([["work", work]]);

/* An id has a name by when it was seen first, and so has a time none. */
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
        .map(([key, each]) => [key, plain(each)]),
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

const quiet = async (): Promise<void> => {
  while (Date.now() - lastAt < 400) {
    await wait(50);
  }
};

/* The last state of each tab, and all other events in their order: how often a
   state is told depends on the moment. */
const summary = (from: number): unknown => {
  const some = events.slice(from);
  const last = new Map<string, unknown>();
  const others: Told[] = [];
  for (const { kind, value } of some) {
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
  return { others: others.map(({ kind, value }) => ({ [kind]: plain(value) })), last: Object.fromEntries([...last].map(([key, value]) => [plain(key), plain(value)])) };
};

const untilTold = async (from: number, tab: string, state: string): Promise<void> => {
  const until = Date.now() + 15_000;
  const isTold = (): boolean => {
    if (state === "exited") {
      return events.slice(from).some((event) => event.kind === "shellExited" && event.value["tabId"] === tab);
    }
    /* A turn that ends has to have begun. */
    const states = events.slice(from).filter((event) => event.kind === "claudeState" && event.value["tabId"] === tab).map((event) => event.value["turn"]);
    const begun = states.findIndex((turn) => turn === "TURN_STATE_WORKING" || turn === "TURN_STATE_WAITING_FOR_YOU");
    return begun !== -1 && states.at(-1) === state;
  };
  while (!isTold()) {
    if (Date.now() > until) {
      log.push(`waited in vain for ${tab} ${state}\n`);
      return;
    }
    await wait(20);
  }
};

const told: unknown[] = [];
try {
  for (let tries = 0; !existsSync(socketPath) && tries < 400; tries += 1) {
    await wait(50);
  }
  listen();
  /* The sign-in, the agents and the limits are read soon after the start. */
  await wait(2500);
  await quiet();
  told.push({ start: summary(0) });
  for (const step of calls) {
    const from = events.length;
    const answer = await post(step.call, filled(step.with ?? {}) as object);
    for (const [name, path] of Object.entries(step.keep ?? {})) {
      known.set(name, String(at(answer.body, path) ?? ""));
    }
    if (step.until !== undefined) {
      await untilTold(from, String(filled(step.until[0])), step.until[1]);
    }
    lastAt = Date.now();
    await quiet();
    /* The question that waits now, for the calls that answer it. */
    for (const event of events.slice(from)) {
      const item = event.value["item"] as Record<string, Record<string, unknown>> | undefined;
      const question = item?.["permission"] ?? item?.["question"] ?? item?.["plan"];
      if (question !== undefined && question["answered"] !== true) {
        known.set("question", String(question["requestId"]));
      }
    }
    told.push({ call: step.call, with: plain(filled(step.with ?? {})), answer: plain(answer), events: summary(from) });
  }
} finally {
  await ended(child);
  for (const holder of holders) {
    await ended(holder);
  }
  if (process.env["DRIVE_LOG"] !== undefined) {
    writeFileSync(process.env["DRIVE_LOG"], `${log.join("")}\n`);
  }
  process.stdout.write(`${JSON.stringify(told, undefined, 1)}\n`);
  rmSync(base, { recursive: true, force: true });
}
process.exit(0);
