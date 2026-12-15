import type { ContentChunk, SessionConfigOption, SessionUpdate } from "@agentclientprotocol/sdk";
import type { Item } from "../gen/desk/v1/claude_pb.js";
import type { Transcript } from "../claude/transcript.ts";
import type { Tasks } from "../claude/tasks.ts";
import * as pulse from "../claude/liveness.ts";
import { isSettled, textOfBlock, toolCallOf } from "./tools.ts";

export type UpdateSink = {
  readonly item: (item: Item) => void;
  readonly delta: (itemId: string, text: string) => void;
  readonly living: (update: (current: pulse.Liveness) => pulse.Liveness) => void;
  readonly tasks: (tasks: Tasks) => void;
  readonly config: (options: readonly SessionConfigOption[]) => void;
  readonly context: (used: number, size: number) => void;
  readonly commands: (names: readonly string[]) => void;
  readonly title: (title: string) => void;
  readonly notice: (text: string) => void;
};

type RunKind = "user" | "assistant" | "thought";

type Run = { readonly kind: RunKind; readonly id: string; readonly messageId: string; text: string };

export type Updates = {
  readonly apply: (update: SessionUpdate) => void;
  readonly breakRun: () => void;
};

const caseOf = (kind: RunKind): "userText" | "assistantText" | "thinking" => {
  switch (kind) {
    case "user": {
      return "userText";
    }
    case "assistant": {
      return "assistantText";
    }
    case "thought": {
      return "thinking";
    }
  }
};

export const createUpdates = (transcript: Transcript, sink: UpdateSink, now: () => Date): Updates => {
  const self: { run: Run | undefined } = { run: undefined };

  const chunk = (kind: RunKind, update: ContentChunk): void => {
    const text = textOfBlock(update.content);
    if (text === "") {
      return;
    }
    const messageId = update.messageId ?? "";
    const current = self.run;
    const at = now();
    if (current?.kind === kind && current.messageId === messageId) {
      current.text += text;
      const item = transcript.put(current.id, "", { case: caseOf(kind), value: current.text }, at);
      if (kind === "assistant") {
        sink.delta(current.id, text);
      } else {
        sink.item(item);
      }
    } else {
      const run: Run = { kind, id: crypto.randomUUID(), messageId, text };
      self.run = run;
      sink.item(transcript.put(run.id, "", { case: caseOf(kind), value: text }, at));
      if (kind !== "user") {
        sink.living((live) => pulse.blockStarted(live, kind === "thought" ? "thinking" : "text", "", at));
      }
    }
    if (kind === "assistant") {
      sink.living((live) => pulse.streamed(live, text.length));
    } else if (kind === "thought") {
      sink.living((live) => pulse.thinkingDelta(live, text));
    }
  };

  const tool = (update: Extract<SessionUpdate, { sessionUpdate: "tool_call" | "tool_call_update" }>): void => {
    self.run = undefined;
    const existing = transcript.get(update.toolCallId);
    const before = existing?.content.case === "toolCall" ? existing.content.value : undefined;
    const call = toolCallOf(before, update);
    const at = now();
    sink.item(transcript.put(update.toolCallId, "", { case: "toolCall", value: call }, at));
    if (call.done) {
      sink.living((live) => pulse.toolsReturned(live, [call.toolUseId], at));
    } else if (before === undefined || !isSettled(update.status)) {
      sink.living((live) => pulse.toolsCalled(live, [{ id: call.toolUseId, name: call.name, summary: call.summary }], at));
    }
  };

  const apply = (update: SessionUpdate): void => {
    switch (update.sessionUpdate) {
      case "user_message_chunk": {
        chunk("user", update);
        break;
      }
      case "agent_message_chunk": {
        chunk("assistant", update);
        break;
      }
      case "agent_thought_chunk": {
        chunk("thought", update);
        break;
      }
      case "tool_call":
      case "tool_call_update": {
        tool(update);
        break;
      }
      case "plan": {
        sink.tasks(update.entries.map((entry, index) => ({ id: String(index + 1), content: entry.content, status: entry.status })));
        break;
      }
      case "config_option_update": {
        sink.config(update.configOptions);
        break;
      }
      case "usage_update": {
        sink.context(update.used, update.size);
        break;
      }
      case "available_commands_update": {
        sink.commands(update.availableCommands.map((command) => command.name));
        break;
      }
      case "session_info_update": {
        if (typeof update.title === "string" && update.title !== "") {
          sink.title(update.title);
        }
        break;
      }
      case "notice": {
        self.run = undefined;
        sink.notice([update.title, update.description ?? ""].filter((part) => part !== "").join("\n"));
        break;
      }
      case "plan_update":
      case "plan_removed":
      case "current_mode_update":
      case "compaction_update":
      case "compaction_summary_chunk":
      case "subagent_update":
      case "session_message":
      case "session_message_chunk": {
        break;
      }
    }
  };

  return {
    apply,
    breakRun: () => {
      self.run = undefined;
    },
  };
};
