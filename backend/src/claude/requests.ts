import type { CanUseTool, PermissionResult } from "@anthropic-ai/claude-agent-sdk";
import { create } from "@bufbuild/protobuf";
import { randomUUID } from "node:crypto";
import {
  PermissionRequestSchema,
  PlanRequestSchema,
  QuestionOptionSchema,
  QuestionRequestSchema,
  QuestionSchema,
  type Item,
} from "../gen/desk/v1/claude_pb.js";
import { RefusedError } from "../refused.ts";
import { field } from "./blocks.ts";
import { summarize } from "./describe.ts";
import { questionsOf } from "./questions.ts";
import type { Transcript } from "./transcript.ts";

export type Answer =
  | { readonly kind: "allow" }
  | { readonly kind: "deny"; readonly message: string }
  | { readonly kind: "answers"; readonly answers: Readonly<Record<string, string>> };

export type Requests = {
  readonly canUseTool: CanUseTool;
  readonly answer: (requestId: string, answer: Answer) => void;
  readonly settleAll: () => void;
  readonly waiting: () => boolean;
};

type Kind = "permission" | "question" | "plan";

type Pending = {
  readonly input: Record<string, unknown>;
  readonly resolve: (result: PermissionResult) => void;
};

export type RequestsDeps = {
  readonly transcript: Transcript;
  readonly item: (item: Item) => void;
  readonly changed: (waiting: boolean) => void;
  readonly unattended: () => boolean;
  readonly now: () => Date;
};

const deniedByOwner = "The owner denied this.";

const nobodyHere: Readonly<Record<Kind, string>> = {
  permission:
    "This did not run: Claude Code asks before it even with permissions bypassed, and nobody watches this session to answer. Do it another way, for instance by naming the exact files instead of a pattern or a variable, or leave it out.",
  question: "Nobody watches this session to answer. Decide it yourself, or put it to the owner the way your instructions say.",
  plan: "Nobody watches this session to approve a plan. Carry on by your instructions.",
};

const kindOf = (toolName: string): Kind => {
  if (toolName === "AskUserQuestion") {
    return "question";
  }
  return toolName === "ExitPlanMode" ? "plan" : "permission";
};

const contentOf = (
  kind: Kind,
  requestId: string,
  toolName: string,
  input: Record<string, unknown>,
  title: string | undefined,
): Item["content"] => {
  switch (kind) {
    case "question": {
      return {
        case: "question",
        value: create(QuestionRequestSchema, {
          requestId,
          questions: questionsOf(input).map((question) =>
            create(QuestionSchema, {
              header: question.header,
              question: question.question,
              multiSelect: question.multiSelect,
              options: question.options.map((option) => create(QuestionOptionSchema, option)),
            }),
          ),
        }),
      };
    }
    case "plan": {
      return { case: "plan", value: create(PlanRequestSchema, { requestId, plan: field(input, "plan") ?? "" }) };
    }
    case "permission": {
      return {
        case: "permission",
        value: create(PermissionRequestSchema, {
          requestId,
          toolName,
          inputJson: JSON.stringify(input, null, 2),
          summary: title ?? summarize(input),
        }),
      };
    }
  }
};

export const createRequests = (deps: RequestsDeps): Requests => {
  const pending = new Map<string, Pending>();

  const answered = (requestId: string, allowed: boolean, answers: Readonly<Record<string, string>> = {}): void => {
    const item = deps.transcript.get(requestId);
    if (item === undefined) {
      return;
    }
    const content = ((): Item["content"] | undefined => {
      switch (item.content.case) {
        case "permission": {
          return { case: "permission", value: create(PermissionRequestSchema, { ...item.content.value, answered: true, allowed }) };
        }
        case "question": {
          return { case: "question", value: create(QuestionRequestSchema, { ...item.content.value, answered: true, answers: { ...answers } }) };
        }
        case "plan": {
          return { case: "plan", value: create(PlanRequestSchema, { ...item.content.value, answered: true, approved: allowed }) };
        }
        case "userText":
        case "assistantText":
        case "thinking":
        case "toolCall":
        case "compaction":
        case "notice":
        case "interrupted":
        case "claudeNotice":
        case "workedMs":
        case undefined: {
          return undefined;
        }
      }
    })();
    if (content !== undefined) {
      deps.item(deps.transcript.put(item.id, item.parentToolUseId, content, deps.now()));
    }
  };

  const settle = (requestId: string, result: PermissionResult, allowed: boolean, answers?: Readonly<Record<string, string>>): void => {
    const request = pending.get(requestId);
    if (request === undefined) {
      return;
    }
    pending.delete(requestId);
    request.resolve(result);
    answered(requestId, allowed, answers);
    deps.changed(pending.size > 0);
  };

  const canUseTool: CanUseTool = (toolName, input, options) => {
    const kind = kindOf(toolName);
    const requestId = randomUUID();
    const parent = deps.transcript.get(options.toolUseID)?.parentToolUseId ?? "";
    const put = (): void => {
      deps.item(deps.transcript.put(requestId, parent, contentOf(kind, requestId, toolName, input, options.title), deps.now()));
    };
    if (deps.unattended()) {
      put();
      answered(requestId, false);
      return Promise.resolve({ behavior: "deny", message: nobodyHere[kind] });
    }
    return new Promise<PermissionResult>((resolve) => {
      pending.set(requestId, { input, resolve });
      put();
      deps.changed(true);
      options.signal.addEventListener(
        "abort",
        () => {
          settle(requestId, { behavior: "deny", message: deniedByOwner }, false);
        },
        { once: true },
      );
    });
  };

  const answer = (requestId: string, reply: Answer): void => {
    const request = pending.get(requestId);
    if (request === undefined) {
      throw new RefusedError("notFound", "That request is no longer waiting");
    }
    switch (reply.kind) {
      case "allow": {
        settle(requestId, { behavior: "allow", updatedInput: request.input }, true);
        break;
      }
      case "deny": {
        settle(requestId, { behavior: "deny", message: reply.message === "" ? deniedByOwner : reply.message }, false);
        break;
      }
      case "answers": {
        settle(requestId, { behavior: "allow", updatedInput: { ...request.input, answers: reply.answers } }, true, reply.answers);
        break;
      }
    }
  };

  const settleAll = (): void => {
    for (const requestId of pending.keys()) {
      settle(requestId, { behavior: "deny", message: deniedByOwner }, false);
    }
  };

  return { canUseTool, answer, settleAll, waiting: () => pending.size > 0 };
};
