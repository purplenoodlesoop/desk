import { create } from "@bufbuild/protobuf";
import { randomUUID } from "node:crypto";
import type { PermissionOption, PermissionOptionKind, RequestPermissionRequest, RequestPermissionResponse } from "@agentclientprotocol/sdk";
import { PermissionRequestSchema, type Item } from "../gen/desk/v1/claude_pb.js";
import type { Answer } from "../claude/requests.ts";
import type { Transcript } from "../claude/transcript.ts";
import { RefusedError } from "../refused.ts";

export type Permissions = {
  readonly ask: (request: RequestPermissionRequest, signal: AbortSignal) => Promise<RequestPermissionResponse>;
  readonly answer: (requestId: string, answer: Answer) => void;
  readonly cancelAll: () => void;
  readonly waiting: () => boolean;
};

export type PermissionsDeps = {
  /** Who answers a request now: the owner; on auto, deskd for what the agent
      asks as a matter of course; in a tab whose tools run unasked, deskd. */
  readonly answers: () => "owner" | "auto" | "unasked";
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

/** A request the agent would also take a standing yes to: it asks as a matter of course. */
const isOrdinary = (request: RequestPermissionRequest): boolean => !forAPerson(request) && request.options.some((option) => option.kind === "allow_always");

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

  const ask = (request: RequestPermissionRequest, signal: AbortSignal): Promise<RequestPermissionResponse> => {
    switch (deps.answers()) {
      case "unasked": {
        // Nobody is there: what needs a person is refused, never waited on.
        return Promise.resolve(decided(request, !forAPerson(request)));
      }
      case "auto": {
        return isOrdinary(request) ? Promise.resolve(decided(request, true)) : asked(request, signal);
      }
      case "owner": {
        return asked(request, signal);
      }
    }
  };

  const asked = (request: RequestPermissionRequest, signal: AbortSignal): Promise<RequestPermissionResponse> =>
    new Promise((resolve) => {
      const requestId = randomUUID();
      const tool = deps.transcript.get(request.toolCall.toolCallId);
      const call = tool?.content.case === "toolCall" ? tool.content.value : undefined;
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
              summary: request.toolCall.title ?? call?.summary ?? "",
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
