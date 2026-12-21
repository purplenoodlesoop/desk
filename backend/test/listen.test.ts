import assert from "node:assert/strict";
import { request as http1Request } from "node:http";
import { connect as http2Connect } from "node:http2";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { isPeer, listener } from "../src/host/listen.ts";
import { judgeSignIn } from "../src/gate/sign-in.ts";

const handler = (request: { httpVersion: string }, response: { end: (body: string) => void }): void => {
  response.end(`over ${request.httpVersion}`);
};

const viaHttp1 = (socketPath: string): Promise<string> =>
  new Promise((resolve, reject) => {
    const sent = http1Request({ socketPath, path: "/", method: "POST" }, (response) => {
      let body = "";
      response.on("data", (chunk: Buffer) => {
        body += chunk.toString();
      });
      response.on("end", () => {
        resolve(body);
      });
    });
    sent.on("error", reject);
    sent.end();
  });

const viaHttp2 = (socketPath: string): Promise<string> =>
  new Promise((resolve, reject) => {
    const session = http2Connect("http://localhost", { path: socketPath } as never);
    session.on("error", reject);
    const stream = session.request({ ":path": "/", ":method": "POST" });
    let body = "";
    stream.on("data", (chunk: Buffer) => {
      body += chunk.toString();
    });
    stream.on("end", () => {
      session.close();
      resolve(body);
    });
    stream.end();
  });

await test("the API is served to the app over HTTP/2 and to programs over HTTP/1.1", async () => {
  const dir = mkdtempSync(join(tmpdir(), "deskd-listen-"));
  const servers = [listener("http2", handler, () => true), listener("http1", handler, () => true)];
  try {
    for (const [index, server] of servers.entries()) {
      await new Promise<void>((resolve) => {
        server.listen(join(dir, `${String(index)}.sock`), resolve);
      });
    }
    assert.equal(await viaHttp2(join(dir, "0.sock")), "over 2.0");
    assert.equal(await viaHttp1(join(dir, "1.sock")), "over 1.1");
  } finally {
    for (const server of servers) {
      server.close();
    }
    rmSync(dir, { recursive: true, force: true });
  }
});

await test("only listed peers are served, however the address is written", () => {
  const peers = new Set(["10.66.0.22", "10.66.0.2"]);
  assert.equal(isPeer(peers, "10.66.0.22"), true);
  assert.equal(isPeer(peers, "::ffff:10.66.0.2"), true);
  assert.equal(isPeer(peers, "10.66.0.40"), false);
  assert.equal(isPeer(peers, undefined), false);
});

await test("a subscription token is accepted only when deskd put it there from its own file", () => {
  const status = JSON.stringify({ loggedIn: true, authMethod: "oauth_token", apiProvider: "firstParty", subscriptionType: "max" });
  const now = new Date("2026-12-21T00:00:00Z");
  assert.equal(judgeSignIn(status, now).verdict.kind, "refused");
  assert.equal(judgeSignIn(status, now, undefined, true).verdict.kind, "admitted");
  const asForgeReports = JSON.stringify({ loggedIn: true, authMethod: "oauth_token", apiProvider: "firstParty", loginExpiresAt: null, apiKeySource: null });
  assert.equal(judgeSignIn(asForgeReports, now, undefined, true).verdict.kind, "admitted");
  const keyed = JSON.stringify({ loggedIn: true, authMethod: "api_key", apiProvider: "firstParty", apiKeySource: "ANTHROPIC_API_KEY" });
  assert.equal(judgeSignIn(keyed, now, undefined, true).verdict.kind, "refused");
});
