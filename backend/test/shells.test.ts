import assert from "node:assert/strict";
import { spawn, type ChildProcess } from "node:child_process";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { createShells, type HeldTerminal, type Shells } from "../src/shell/shells.ts";

const holderMain = fileURLToPath(new URL("../src/shell/main.ts", import.meta.url));

/* Each deskd here is one `createShells`; the holder is the real process. */
const withHolder = async (run: (deskd: () => Shells, started: () => number) => Promise<void>): Promise<void> => {
  const home = await mkdtemp(join(tmpdir(), "desk-"));
  const holders: ChildProcess[] = [];
  const start = (): void => {
    holders.push(spawn(process.execPath, [holderMain], { env: { ...process.env, DESK_HOME: home }, stdio: "ignore" }));
  };
  try {
    await run(
      () => createShells({ socket: join(home, "shells.sock"), start, log: () => undefined }),
      () => holders.length,
    );
  } finally {
    for (const holder of holders) {
      holder.kill("SIGKILL");
    }
    await rm(home, { recursive: true, force: true });
  }
};

type Seen = { readonly terminal: HeldTerminal; readonly exits: number[] };

const attach = (shells: Shells, tabId: string, command?: string): Seen => {
  const exits: number[] = [];
  const terminal = shells.attach(
    { tabId, shell: "/bin/sh", command, cwd: "/", env: { PATH: "/usr/bin:/bin", HOME: "/", PS1: "$ " } },
    {
      output: () => undefined,
      foreground: () => undefined,
      exited: (code) => {
        exits.push(code);
      },
    },
  );
  return { terminal, exits };
};

const shown = (seen: Seen): string => seen.terminal.read().data.toString("utf8");

const until = async (what: string, ready: () => boolean): Promise<void> => {
  const deadline = Date.now() + 15_000;
  while (!ready()) {
    if (Date.now() > deadline) {
      throw new Error(`timed out waiting for ${what}`);
    }
    await new Promise<void>((resolve) => {
      setTimeout(resolve, 10);
    });
  }
};

const type = (seen: Seen, text: string): void => {
  seen.terminal.write(new TextEncoder().encode(text));
};

await test("a shell outlives the deskd that opened it: the next one finds the same shell, what it showed, and what ran on meanwhile", async () => {
  await withHolder(async (deskd, started) => {
    const before = attach(deskd(), "tab");
    /* Typed at once, before the shell exists: it must arrive, in order. */
    type(before, "kept=yes; echo one-$((20+3))\n");
    await until("the first command", () => shown(before).includes("one-23"));
    type(before, "(sleep 1; echo late-$((40+2))) &\n");
    await until("the background job", () => shown(before).includes("&"));
    before.terminal.detach();

    await new Promise<void>((resolve) => {
      setTimeout(resolve, 1500);
    });
    const after = attach(deskd(), "tab");
    await after.terminal.ready;
    assert.ok(shown(after).includes("one-23"), "what it showed before");
    assert.ok(shown(after).includes("late-42"), "what it wrote while no deskd was there");
    type(after, "echo still-$kept\n");
    await until("the same shell to answer", () => shown(after).includes("still-yes"));
    assert.equal(started(), 1);
    assert.deepEqual(before.exits, []);
  });
});

await test("closing a tab ends its shell, a tab gone meanwhile loses its own, and an ended command keeps its exit code", async () => {
  await withHolder(async (deskd, started) => {
    const shells = deskd();
    const [closed, gone, stays, ended] = [attach(shells, "closed"), attach(shells, "gone"), attach(shells, "stays"), attach(shells, "ended", "echo done; exit 7")];
    await Promise.all([closed, gone, stays, ended].map((seen) => seen.terminal.ready));
    assert.equal(started(), 1, "tabs opened together start one holder");
    await until("the command to end", () => ended.exits.length > 0);
    type(stays, "mine=still\n");
    closed.terminal.close();
    for (const seen of [gone, stays, ended]) {
      seen.terminal.detach();
    }

    const next = deskd();
    await next.keepOnly((tabId) => tabId !== "gone");
    const again = { closed: attach(next, "closed"), gone: attach(next, "gone"), stays: attach(next, "stays"), ended: attach(next, "ended") };
    await Promise.all(Object.values(again).map((seen) => seen.terminal.ready));
    for (const seen of [again.closed, again.gone, again.stays]) {
      type(seen, "echo is-$mine.\n");
    }
    await until("the shell that stayed", () => shown(again.stays).includes("is-still."));
    await until("a new shell for the closed tab", () => shown(again.closed).includes("is-."));
    await until("a new shell for the gone tab", () => shown(again.gone).includes("is-."));
    assert.deepEqual(again.ended.exits, [7]);
    assert.ok(shown(again.ended).includes("done"));
  });
});
