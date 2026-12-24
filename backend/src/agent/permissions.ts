import { normalize } from "node:path";
import { create } from "@bufbuild/protobuf";
import { randomUUID } from "node:crypto";
import type { PermissionOption, PermissionOptionKind, RequestPermissionRequest, RequestPermissionResponse } from "@agentclientprotocol/sdk";
import { PermissionRequestSchema, type Item } from "../gen/desk/v1/claude_pb.js";
import type { Answer } from "../claude/requests.ts";
import type { Transcript } from "../claude/transcript.ts";
import { RefusedError } from "../refused.ts";
import type { Action, Verdict } from "./judge.ts";
import { consentOf, type Consent } from "./provider.ts";
import { mayHoldSecret, secretIn } from "./secrets.ts";

export type Permissions = {
  readonly ask: (request: RequestPermissionRequest, signal: AbortSignal) => Promise<RequestPermissionResponse>;
  readonly answer: (requestId: string, answer: Answer) => void;
  readonly cancelAll: () => void;
  readonly waiting: () => boolean;
};

export type PermissionsDeps = {
  /** A tab whose tools run unasked: every request is answered at once. */
  readonly unasked: boolean;
  /** Who reads a request first now, on auto; nobody in a tab that asks. */
  readonly judge: () => { readonly name: string; readonly notes: readonly string[]; readonly decide: (action: Pick<Action, "tool" | "input">) => Promise<Verdict> } | undefined;
  readonly transcript: Transcript;
  readonly item: (item: Item) => void;
  readonly changed: (waiting: boolean) => void;
  readonly now: () => Date;
};

type Pending = {
  readonly options: readonly PermissionOption[];
  readonly resolve: (response: RequestPermissionResponse) => void;
};

const cancelled: RequestPermissionResponse = { outcome: { outcome: "cancelled" } };

const preferred = (allowed: boolean): readonly PermissionOptionKind[] =>
  allowed ? ["allow_once", "allow_always"] : ["reject_once", "reject_always"];

export const chosenOption = (options: readonly PermissionOption[], allowed: boolean): PermissionOption | undefined =>
  preferred(allowed)
    .map((kind) => options.find((option) => option.kind === kind))
    .find((option) => option !== undefined);

const decided = (request: RequestPermissionRequest, allowed: boolean): RequestPermissionResponse => {
  const option = chosenOption(request.options, allowed);
  return option === undefined ? cancelled : { outcome: { outcome: "selected", optionId: option.optionId } };
};

/* Kiro asks in the same way when a guard of the machine's wants a person to
   decide, and before what it holds to be unsafe. */
const forAPerson = (request: RequestPermissionRequest): boolean => /^(?:hook-ask-|safety-override-)/u.test(request.toolCall.toolCallId);

/* A file whose name says that it may hold a secret, or a hidden one, such as
   git's own or a pipeline's. */
const guarded = /(?:^|\/)\.|secret|credential|passw|token|\.(?:pem|key|p12|jks|keystore)$/iu;

const isFile = ({ capability }: Consent): boolean => capability === "fs_read" || capability === "fs_write";

/** Reading or changing an ordinary file of the project, which its git has. */
export const inProject = (asked: Consent): boolean =>
  asked.ordinary &&
  isFile(asked) &&
  asked.resource !== "" &&
  !asked.resource.startsWith("/") &&
  !asked.resource.startsWith("~") &&
  !asked.resource.split("/").includes("..") &&
  !guarded.test(asked.resource);

/** Reading a note that was written for the agent, in one of the folders given. */
export const inNotes = (asked: Consent, folders: readonly string[]): boolean =>
  asked.implicit && asked.capability === "fs_read" && asked.resource.endsWith(".md") && folders.some((folder) => normalize(asked.resource).startsWith(`${folder}/`));

const metaOf = (request: RequestPermissionRequest): Consent | undefined => {
  const { _meta: meta } = request;
  return consentOf(meta);
};

const inputOf = (request: RequestPermissionRequest): string => {
  const raw: unknown = request.toolCall.rawInput;
  try {
    return raw === undefined || raw === null ? "" : JSON.stringify(raw, null, 2);
  } catch {
    return "";
  }
};

export const createPermissions = (deps: PermissionsDeps): Permissions => {
  const pending = new Map<string, Pending>();
  /* The call the judge allowed last. Kiro asks a second time for the same
     command, to read the folder that it runs in. */
  const self = { cleared: "" };

  const settle = (requestId: string, response: RequestPermissionResponse, allowed: boolean): void => {
    const request = pending.get(requestId);
    if (request === undefined) {
      return;
    }
    pending.delete(requestId);
    request.resolve(response);
    const item = deps.transcript.get(requestId);
    if (item?.content.case === "permission") {
      deps.item(
        deps.transcript.put(
          item.id,
          item.parentToolUseId,
          { case: "permission", value: create(PermissionRequestSchema, { ...item.content.value, answered: true, allowed }) },
          deps.now(),
        ),
      );
    }
    deps.changed(pending.size > 0);
  };

  const callOf = (request: RequestPermissionRequest): { readonly name: string; readonly inputJson: string; readonly summary: string } | undefined => {
    const item = deps.transcript.get(request.toolCall.toolCallId);
    return item?.content.case === "toolCall" ? item.content.value : undefined;
  };

  /* The command as Kiro will run it, and what the tool was called with, such as
     the folder to run it in. */
  const actionOf = (request: RequestPermissionRequest): Pick<Action, "tool" | "input"> => {
    const consent = metaOf(request);
    const given = inputOf(request);
    const input = given === "" ? (callOf(request)?.inputJson ?? "") : given;
    return {
      tool: consent?.tool ?? request.toolCall.title ?? "a tool",
      input: [consent?.command ?? "", input].filter((part) => part !== "").join("\n\nCalled with: "),
    };
  };

  /* What of a request may hold a secret: the file it is about, or one that its
     command names. No model decides on that. */
  const secretOf = (request: RequestPermissionRequest): string | undefined => {
    const consent = metaOf(request);
    if (consent !== undefined && isFile(consent)) {
      return mayHoldSecret(consent.resource) ? consent.resource : undefined;
    }
    return secretIn(actionOf(request).input);
  };

  const isItsFolder = (request: RequestPermissionRequest, consent: Consent): boolean =>
    consent.ordinary && consent.capability === "fs_read" && consent.resource === "." && request.toolCall.toolCallId === self.cleared;

  const judged = async (request: RequestPermissionRequest, signal: AbortSignal): Promise<RequestPermissionResponse> => {
    const judge = deps.judge();
    if (judge === undefined || forAPerson(request)) {
      return asked(request, signal);
    }
    const secret = secretOf(request);
    if (secret !== undefined) {
      return asked(request, signal, `Always asked: ${secret} may hold a secret`);
    }
    const consent = metaOf(request);
    if (consent !== undefined && (inProject(consent) || inNotes(consent, judge.notes) || isItsFolder(request, consent))) {
      return decided(request, true);
    }
    const verdict = await judge.decide(actionOf(request));
    if (signal.aborted) {
      return cancelled;
    }
    if (!verdict.allowed || deps.judge() === undefined) {
      return asked(request, signal, `${judge.name}: ${verdict.reason}`);
    }
    self.cleared = request.toolCall.toolCallId;
    note(request, `${judge.name}: ${verdict.reason}`);
    return decided(request, true);
  };

  /* Where nobody is there, what needs a person is refused, never waited on. */
  const ask = (request: RequestPermissionRequest, signal: AbortSignal): Promise<RequestPermissionResponse> =>
    deps.unasked ? Promise.resolve(decided(request, !forAPerson(request))) : judged(request, signal);

  /* What is asked, with the file it is about: Kiro's own title is only "Read File". */
  const titleOf = (request: RequestPermissionRequest): string => {
    const title = request.toolCall.title ?? callOf(request)?.summary ?? "";
    const consent = metaOf(request);
    return consent === undefined || !isFile(consent) || title.includes(consent.resource) ? title : `${title}: ${consent.resource}`;
  };

  const described = (request: RequestPermissionRequest, remark: string): string =>
    [titleOf(request), remark].filter((part) => part !== "").join("\n\n");

  /** A line of what was allowed, and why. */
  const note = (request: RequestPermissionRequest, remark: string): void => {
    const requestId = randomUUID();
    deps.item(
      deps.transcript.put(
        requestId,
        "",
        {
          case: "permission",
          value: create(PermissionRequestSchema, {
            requestId,
            toolName: remark,
            summary: titleOf(request),
            answered: true,
            allowed: true,
          }),
        },
        deps.now(),
      ),
    );
  };

  const asked = (request: RequestPermissionRequest, signal: AbortSignal, remark = ""): Promise<RequestPermissionResponse> =>
    new Promise((resolve) => {
      const requestId = randomUUID();
      const call = callOf(request);
      const input = inputOf(request);
      pending.set(requestId, { options: request.options, resolve });
      deps.item(
        deps.transcript.put(
          requestId,
          "",
          {
            case: "permission",
            value: create(PermissionRequestSchema, {
              requestId,
              toolName: request.toolCall.name ?? call?.name ?? "Tool",
              inputJson: input === "" ? (call?.inputJson ?? "") : input,
              summary: described(request, remark),
            }),
          },
          deps.now(),
        ),
      );
      deps.changed(true);
      signal.addEventListener(
        "abort",
        () => {
          settle(requestId, cancelled, false);
        },
        { once: true },
      );
    });

  const answer = (requestId: string, reply: Answer): void => {
    const request = pending.get(requestId);
    if (request === undefined) {
      throw new RefusedError("notFound", "That request is no longer waiting");
    }
    if (reply.kind === "answers") {
      throw new RefusedError("invalid", "This request takes allow or deny");
    }
    const allowed = reply.kind === "allow";
    const option = chosenOption(request.options, allowed);
    settle(requestId, option === undefined ? cancelled : { outcome: { outcome: "selected", optionId: option.optionId } }, allowed);
  };

  const cancelAll = (): void => {
    for (const requestId of pending.keys()) {
      settle(requestId, cancelled, false);
    }
  };

  return { ask, answer, cancelAll, waiting: () => pending.size > 0 };
};
