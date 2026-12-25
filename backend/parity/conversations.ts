/* Files of conversations with every kind of row that Claude Code writes, put
   together at random and with invented content, and what the Agent SDK makes of
   them, for deskd/Claude/ParityTests.kelp. Printed as JSON. */
import { forkSession, getSessionInfo, getSessionMessages, listSessions } from "@anthropic-ai/claude-agent-sdk";
import { mkdirSync, mkdtempSync, readFileSync, realpathSync, utimesSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const count = 1500;

/* The same every time (mulberry32). */
const seeded = (seed: number): (() => number) => {
  let state = seed;
  return () => {
    state = (state + 0x6d2b79f5) | 0;
    let mixed = Math.imul(state ^ (state >>> 15), 1 | state);
    mixed = (mixed + Math.imul(mixed ^ (mixed >>> 7), 61 | mixed)) ^ mixed;
    return ((mixed ^ (mixed >>> 14)) >>> 0) / 4294967296;
  };
};

const random = seeded(20261225);
const chance = (part: number): boolean => random() < part;
const below = (end: number): number => Math.floor(random() * end);
const pick = <T>(items: readonly T[]): T => items[below(items.length)] as T;

const hex = (length: number): string => Array.from({ length }, () => "0123456789abcdef"[below(16)]).join("");
const uuid = (): string => `${hex(8)}-${hex(4)}-4${hex(3)}-8${hex(3)}-${hex(12)}`;

type Row = Record<string, unknown>;

const titled = (name: string, value: string): Row => ({ type: name, [{ "custom-title": "customTitle", "ai-title": "aiTitle", "last-prompt": "lastPrompt", summary: "summary" }[name] ?? name]: value });

const texts = [
  "  Two\nlines and <b>more</b>  ",
  "<bash-input> ls -l </bash-input>",
  "<task-notification>news</task-notification>",
  "<command-name></command-name>",
  "[Request interrupted by user for tool use]",
  "Before\n\n<pasted_content id=\"1a2b\">\nwhat was\npasted\n</pasted_content id=\"1a2b\">\n\nand after",
  "<pasted_content id=\"1a2b\">\nnever ends",
  "Long ".repeat(70),
  "Hello",
  "Build it",
  "[Request interrupted by user]",
  "[This turn ended before it finished.] More",
  "<command-name>/cost</command-name>",
  "<local-command-stdout>1 dollar</local-command-stdout>",
  "<local-command-caveat>Not for Claude.</local-command-caveat>",
];

const origins = [
  { kind: "human" },
  { kind: "peer", body: "From another", handback: true, handbackReportText: "All of it" },
  { kind: "task-notification", runId: "run-1", body: "left out" },
  { kind: "task-notification", runId: "not a name" },
  { kind: "plugin", name: "helper" },
  { kind: "plugin", name: "bad name!", asUser: true },
  { kind: "channel" },
];

const some = (part: number, name: string, value: unknown): Row => (chance(part) ? { [name]: value } : {});

const conversation = (sessionId: string): readonly Row[] => {
  const rows: Row[] = [];
  const names: string[] = [];
  const tools: string[] = [];
  let answer = "";
  let clock = Date.parse("2026-12-01T10:00:00Z");
  const place = (): Row => {
    clock += chance(0.1) ? -5000 : below(4000);
    const before = names.at(-1);
    const parentUuid = ((): string | null => {
      if (before === undefined || chance(0.03)) {
        return null;
      }
      if (chance(0.02)) {
        return uuid();
      }
      return chance(0.18) ? pick(names) : before;
    })();
    const own = chance(0.02) && names.length > 0 ? pick(names) : uuid();
    names.push(own);
    return {
      uuid: own,
      parentUuid,
      sessionId,
      timestamp: new Date(clock).toISOString(),
      ...some(0.06, "isSidechain", true),
      ...some(0.02, "teamName", "team"),
      ...some(0.02, "agentId", "a1"),
    };
  };
  const user = (): void => {
    const results = tools.length > 0 && chance(0.55);
    const content = results
      ? Array.from({ length: 1 + below(2) }, () => ({ type: "tool_result", tool_use_id: pick(tools), content: pick(texts), ...some(0.2, "is_error", true) }))
      : chance(0.5)
        ? pick(texts)
        : [{ type: "text", text: pick(texts) }, ...(chance(0.2) ? [{ type: "text", text: pick(texts) }] : [])];
    rows.push({
      type: "user",
      ...place(),
      message: { role: "user", content },
      ...some(0.12, "isMeta", true),
      ...some(0.03, "isCompactSummary", true),
      ...some(0.03, "isVisibleInTranscriptOnly", true),
      ...some(0.15, "origin", pick(origins)),
      ...some(0.05, "promptSource", "typed"),
      ...(results ? some(0.4, "sourceToolAssistantUUID", pick(names)) : {}),
    });
  };
  const assistant = (): void => {
    answer = answer !== "" && chance(0.5) ? answer : `msg_${hex(6)}`;
    const uses = chance(0.5);
    const tool = chance(0.05) && tools.length > 0 ? pick(tools) : `toolu_${hex(6)}`;
    if (uses) {
      tools.push(tool);
    }
    rows.push({
      type: "assistant",
      ...place(),
      message: {
        ...(chance(0.95) ? { id: answer } : {}),
        role: "assistant",
        model: "claude-test",
        content: uses ? [{ type: "tool_use", id: tool, name: "Bash", input: { command: "ls" } }] : [{ type: "text", text: pick(["Done", "", "No response requested."]) }],
      },
      ...some(0.1, "closesQuietTurn", true),
      ...some(0.02, "isMeta", true),
    });
  };
  const queued = (): void => {
    const sent = chance(0.8) ? (chance(0.15) ? pick([...names, uuid()]) : uuid()) : undefined;
    const delivery = chance(0.25) ? pick(["d1", "d2", ""]) : undefined;
    const attachment = {
      type: chance(0.9) ? "queued_command" : pick(["fork_briefing", "other"]),
      prompt: chance(0.7) ? pick(texts) : chance(0.9) ? [{ type: "text", text: pick(texts) }] : 5,
      ...(sent === undefined ? {} : { source_uuid: sent }),
      ...(delivery === undefined ? {} : { delivery_id: delivery }),
      ...some(0.15, "isMeta", true),
      ...some(0.4, "origin", pick(origins)),
      ...some(0.2, "commandMode", pick(["prompt", "task-notification"])),
      ...some(0.2, "runId", pick(["run-2", "not a name"])),
    };
    for (let copy = chance(0.25) ? 2 : 1; copy > 0; copy -= 1) {
      rows.push({ type: "attachment", ...place(), attachment: chance(0.3) ? { ...attachment, prompt: "Another" } : attachment });
    }
    if (chance(0.4)) {
      rows.push({
        type: "queue-operation",
        operation: pick(["remove", "remove", "remove", "enqueue"]),
        reason: pick(["absorbed_mid_turn", "absorbed_mid_turn", "cancelled"]),
        ...(delivery === undefined ? {} : { deliveryId: delivery }),
        ...(sent === undefined ? {} : { commandUuid: sent }),
        sessionId,
      });
    }
  };
  /* A command of Claude Code's own, and what it printed. */
  const command = (): void => {
    const said = [texts.at(-1), texts.at(-3), texts.at(-2), ...(chance(0.3) ? [texts.at(-2)] : [])];
    said.forEach((text, index) => {
      rows.push({ type: "user", ...place(), message: { role: "user", content: text }, ...(index === 0 ? { isMeta: true } : some(0.05, "isMeta", true)) });
      if (chance(0.1)) {
        other();
      }
    });
  };
  const compaction = (): void => {
    const own = place();
    const kept = Array.from({ length: 1 + below(3) }, () => pick(names.length > 1 ? names.slice(0, -1) : names));
    const metadata = pick([
      {},
      { preservedMessages: { anchorUuid: chance(0.6) ? own["uuid"] : pick(names), uuids: [...new Set(kept)] } },
      { preservedSegment: { anchorUuid: chance(0.6) ? own["uuid"] : pick(names), headUuid: pick(names), tailUuid: pick(names) } },
    ]);
    rows.push({ type: "system", subtype: "compact_boundary", ...own, ...(chance(0.7) ? { parentUuid: null } : {}), compactMetadata: { trigger: "auto", preTokens: 5, ...some(0.3, "durationMs", 0), ...some(0.3, "postTokens", 3), ...some(0.2, "runningTurnSends", ["x"]), ...metadata }, ...some(0.5, "logicalParentUuid", names.length > 1 ? pick(names) : null) });
  };
  const other = (): void => {
    rows.push(pick<() => Row>([
      () => ({ type: "progress", ...place(), data: {} }),
      () => ({ type: "system", subtype: "local_command", ...place(), content: "x" }),
      () => ({ ...titled(pick(["custom-title", "ai-title", "last-prompt", "summary"]), pick(["A title", "Another", ""])), sessionId }),
      () => ({ type: "relocated", relocatedCwd: "/", sessionId }),
      () => ({ type: "file-history-snapshot", messageId: uuid(), snapshot: {} }),
    ])());
  };
  /* Rows that name others, and what plugins keep. */
  const naming = (): void => {
    const name = (): string => (names.length > 0 && chance(0.8) ? pick(names) : uuid());
    rows.push({
      ...place(),
      ...pick<Row>([
        { type: "attachment", attachment: { type: "deferred_tools_record", nameOnlyAnnouncements: [name(), name(), 5] } },
        { type: "attachment", attachment: { type: "attachment_answer", rowUuid: name() } },
        { type: "attachment", attachment: { type: "blocked_prompts_withdrawn", prompts: [name()], rest: [name(), 5] } },
        { type: "system", subtype: "model_refusal_fallback", content: "x" },
        { type: "system", subtype: "plugin", content: "", pluginRow: { name: pick(["state:kept", "other"]) } },
        { type: "system", subtype: "plugin", content: "", pluginRow: { name: "state:kept" } },
        { type: "assistant", message: { id: `msg_${hex(6)}`, content: [] }, forkedFrom: { sessionId: uuid(), messageUuid: uuid() } },
        { type: "assistant", message: { id: `msg_${hex(6)}`, content: [] }, requestSessionId: "asked", slug: "s", sentAsUuid: "x" },
      ]),
    });
  };
  /* Whose it is and where it comes from. */
  const provenance = (): void => {
    const about = { sessionId: chance(0.85) ? sessionId : uuid() };
    rows.push({
      ...pick<Row>([
        { type: "api-request-route", provider: pick(["anthropic", "bedrock", "new"]), credential: pick(["login", "key", "new"]) },
        { type: "atis-latch", atis: pick(["", "abc", "a b"]) },
        { type: "tools-used", tools: pick([["Bash"], ["Bash", "", 5, "Agent"]]), ...some(0.3, "stated", ["x", pick(["y", "z"])]) },
        { type: "history-suppression", cause: "x" },
        { type: "isolation-latch", side: pick(["web", "connectors", ""]) },
        { type: "hybrid-organization", organizationUuid: pick([uuid().toUpperCase(), "none"]) },
        { type: "session-owner", accountUuid: pick(["a", ""]), organizationUuid: "o", via: pick(["login", "x"]), ...some(0.5, "restricted", ["ldr", "x"]) },
        { type: "curious-sprout", ...some(0.8, "began", pick(["2026-12-01T10:00:00Z", "2026-11-01T10:00:00Z", "then"])), ...some(0.9, "account", "a"), ...some(0.9, "organization", pick(["o", "p"])) },
        { type: "relocated", relocatedCwd: pick(["/elsewhere", ""]) },
        {
          type: "derived-from",
          v: chance(0.9) ? 1 : 2,
          sessions: [
            { type: "claude_code_session", id: uuid(), via: pick(["resume", "fork", "other"]), ...some(0.3, "started", "then") },
            ...(chance(0.3) ? [{ type: "unknown", id: null, via: "import" }] : []),
          ],
        },
        { type: "content-replacement", replacements: [{ id: hex(4) }, "x"] },
      ]),
      ...about,
    });
  };
  /* Each conversation has much of a few kinds, so that rare things meet. */
  const rare = [command, compaction, naming, provenance, queued, other];
  const often = [pick(rare), pick(rare)];
  const usual = [user, user, user, assistant, assistant, assistant, assistant, queued, other];
  const length = 3 + below(35);
  while (rows.length < length) {
    pick(chance(0.3) ? often : [...usual, ...(chance(0.2) ? rare : [])])();
  }
  return rows;
};

/* Of a file of more than 5 MB the SDK reads only what is still needed. Here it
   takes a small one for that. */
const small = async (): Promise<{ getSessionMessages: typeof getSessionMessages }> => {
  const sizes = [["iw=5242880", "iw=2500"], ["ZB=1048576", "ZB=700"], ["Nje=2097152", "Nje=1000"], ["Mje=67108864", "Mje=9000"]] as const;
  const source = readFileSync(fileURLToPath(import.meta.resolve("@anthropic-ai/claude-agent-sdk")), "utf8");
  const changed = sizes.reduce((text, [usual, less]) => {
    if (text.split(usual).length !== 2) {
      throw new Error(`the SDK has no ${usual}`);
    }
    return text.replace(usual, less);
  }, source);
  const path = join(process.cwd(), "small-sdk.mjs");
  writeFileSync(path, changed);
  return import(pathToFileURL(path).href);
};
const reader = await small();

const home = realpathSync(mkdtempSync(join(tmpdir(), "parity-")));
const folder = join(home, "project");
mkdirSync(folder);
process.env["CLAUDE_CONFIG_DIR"] = home;
const kept = join(home, "projects", folder.replaceAll(/[^a-zA-Z0-9]/gu, "-"));
mkdirSync(kept, { recursive: true });

const cases: { readonly id: string; readonly file: string }[] = [];
for (let index = 0; index < count; index += 1) {
  const id = uuid();
  const lines = conversation(id).map((row) => JSON.stringify(row));
  const file = `${(chance(0.1) ? [...lines.slice(0, 2), "{\"type\":\"user\",\"uu", ...lines.slice(2)] : lines).join("\n")}\n`;
  writeFileSync(join(kept, `${id}.jsonl`), file);
  const messages = await getSessionMessages(id, { dir: folder });
  const latest = await reader.getSessionMessages(id, { dir: folder });
  const names = [...file.matchAll(/"(?:source_)?uuid":"([^"]+)"/gu)].map((found) => found[1] ?? "");
  const upTo = chance(0.03) ? uuid() : pick(names);
  const copy = await forkSession(id, { dir: folder, upToMessageId: upTo, title: "A copy" }).then(
    (made) => readFileSync(join(kept, `${made.sessionId}.jsonl`), "utf8").trim().split("\n").map((line) => JSON.parse(line) as unknown),
    (error: unknown) => (error instanceof Error ? error.message.replaceAll(id, "it").replaceAll(upTo, "the message") : ""),
  );
  const title = (await getSessionInfo(id, { dir: folder }))?.summary;
  cases.push({ id, file, messages, latest, title: title ?? null, upTo, ...(typeof copy === "string" ? { refused: copy } : { copy }) });
}

/* Some of them once more, as the conversations of the folder "/", for a list
   and with a title beside the file. All files of a Nix build are of one time. */
const left = join(process.argv[2] ?? home, "claude");
const there = join(left, "projects", "-");
mkdirSync(there, { recursive: true });
process.env["CLAUDE_CONFIG_DIR"] = left;
const listed = cases.slice(0, 40);
for (const [index, one] of listed.entries()) {
  const next = listed[index + 1];
  const goesOn = index % 9 === 0 && next !== undefined ? `${JSON.stringify({ type: "continued-in", continuedInSessionId: next.id })}\n` : "";
  const elsewhere = index % 7 === 0 ? `${JSON.stringify({ type: "relocated", relocatedCwd: pick(["/", "-", "/no/such"]) })}\n` : "";
  const long = index % 5 === 0 ? `${JSON.stringify({ type: "other", text: "é".repeat(50_000) })}\n` : "";
  writeFileSync(join(there, `${one.id}.jsonl`), one.file + long + elsewhere + goesOn);
  utimesSync(join(there, `${one.id}.jsonl`), 1, 1);
  if (index % 6 === 0) {
    mkdirSync(join(there, one.id));
    writeFileSync(join(there, one.id, "custom-title.json"), JSON.stringify({ customTitle: " Beside\u0007it " }));
  }
}
writeFileSync(join(there, "not-one.jsonl"), "{}\n");
const list = (await listSessions({ dir: "/" })).map((one) => ({ id: one.sessionId, title: one.customTitle ?? one.summary }));
process.stdout.write(JSON.stringify({ cases, list }));
