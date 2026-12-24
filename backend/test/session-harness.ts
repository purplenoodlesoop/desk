import type { AccountInfo } from "@anthropic-ai/claude-agent-sdk";
import { createSession, type BindingPatch, type Session } from "../src/claude/session.ts";
import type { Environment } from "../src/gate/environment.ts";
import { admitted } from "../src/gate/verdict.ts";
import type { Images } from "../src/host/images.ts";
import type { ClaudeBinding } from "../src/layout/workspace.ts";
import { fakeSdk, type FakeSdk } from "./fake-sdk.ts";

export const subscription: AccountInfo = { apiProvider: "firstParty", subscriptionType: "max", apiKeySource: "none" };

export const claudePath = "/opt/claude/bin/claude";

const images: Images = {
  put: (mediaType) => ({ mediaType, file: crypto.randomUUID() }),
  kept: () => false,
  bytes: () => new Uint8Array(),
  read: () => Promise.resolve(undefined),
  keepOnly: () => undefined,
};

export const freshBinding: ClaudeBinding = {
  kind: "claude",
  sessionId: undefined,
  model: undefined,
  effort: undefined,
  permissionMode: undefined,
  running: false,
};

export type Harness = FakeSdk & { readonly session: Session; readonly cwd: string };

export const harness = (options: {
  readonly account?: AccountInfo;
  readonly binding?: ClaudeBinding;
  readonly program?: boolean;
  readonly env?: Environment;
  readonly spent?: (total: number, resumed: boolean) => void;
  readonly onBinding?: (change: BindingPatch) => void;
  /** What Claude Code has saved, when a test needs it. */
  readonly saved?: Partial<FakeSdk["sdk"]>;
  readonly onReset?: () => void;
}): Harness => {
  const fake = fakeSdk(options.account ?? subscription);
  const cwd = "/work/project";
  const session = createSession(
    {
      sdk: { ...fake.sdk, ...options.saved },
      env: options.env ?? {},
      claude: () => Promise.resolve(claudePath),
      admitNew: () => Promise.resolve(admitted),
      stopped: () => ({ kind: "none" }),
      onRateLimit: () => undefined,
      onAccount: () => undefined,
      weekShare: () => 0,
      images,
      log: () => undefined,
      now: () => new Date(0),
    },
    { tabId: "tab", cwd, binding: options.binding ?? freshBinding, queue: [], draft: { text: "", images: [] }, ...(options.program === undefined ? {} : { program: options.program }) },
    {
      state: () => undefined,
      item: () => undefined,
      delta: () => undefined,
      historyReset: options.onReset ?? (() => undefined),
      binding: options.onBinding ?? (() => undefined),
      queue: () => undefined,
      draft: () => undefined,
      waiting: () => undefined,
      turnFinished: () => undefined,
      name: () => undefined,
      ...(options.spent === undefined ? {} : { spent: options.spent }),
    },
  );
  return { ...fake, session, cwd };
};
