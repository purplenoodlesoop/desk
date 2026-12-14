import { create, type MessageInitShape } from "@bufbuild/protobuf";
import { EventSchema, type Event } from "../gen/desk/v1/events_pb.js";

export type EventKind = NonNullable<MessageInitShape<typeof EventSchema>["kind"]>;

export type Bus = {
  readonly publish: (kind: EventKind) => bigint;
  readonly sequence: () => bigint;
  readonly subscribe: (after: bigint, signal: AbortSignal) => AsyncGenerator<Event>;
};

type Limits = {
  readonly capacity: number;
  readonly byteBudget: number;
  readonly start: bigint;
};

const sizeOf = (kind: EventKind): number => {
  switch (kind.case) {
    case "shellOutput": {
      return (kind.value.data?.length ?? 0) + 64;
    }
    case "textDelta": {
      return (kind.value.text?.length ?? 0) * 2 + 64;
    }
    case "workspace":
    case "claudeState":
    case "item":
    case "shellExited":
    case "status":
    case "notify":
    case "historyReset":
    case "resync":
    case undefined: {
      return 1024;
    }
  }
};

type Entry = { readonly event: Event; readonly size: number };

export const createBus = (limits: Limits): Bus => {
  const state = {
    ring: [] as Entry[],
    bytes: 0,
    last: limits.start,
    waiters: new Set<() => void>(),
  };

  const evict = (): void => {
    while (state.ring.length > limits.capacity || (state.bytes > limits.byteBudget && state.ring.length > 1)) {
      const dropped = state.ring.shift();
      state.bytes -= dropped?.size ?? 0;
    }
  };

  const publish = (kind: EventKind): bigint => {
    state.last += 1n;
    const event = create(EventSchema, { sequence: state.last, kind });
    const size = sizeOf(kind);
    state.ring.push({ event, size });
    state.bytes += size;
    evict();
    const waiting = [...state.waiters];
    state.waiters.clear();
    for (const wake of waiting) {
      wake();
    }
    return state.last;
  };

  const resync = (): Event => create(EventSchema, { sequence: state.last, kind: { case: "resync", value: {} } });

  const next = (signal: AbortSignal): Promise<void> =>
    new Promise((resolve) => {
      const wake = (): void => {
        signal.removeEventListener("abort", wake);
        state.waiters.delete(wake);
        resolve();
      };
      state.waiters.add(wake);
      signal.addEventListener("abort", wake, { once: true });
    });

  async function* subscribe(after: bigint, signal: AbortSignal): AsyncGenerator<Event> {
    const cursor = { at: after };
    while (!signal.aborted) {
      const oldest = state.ring[0]?.event.sequence ?? state.last + 1n;
      if (cursor.at > state.last || cursor.at + 1n < oldest) {
        yield resync();
        cursor.at = state.last;
      }
      const pendingEvents = state.ring.filter((entry) => entry.event.sequence > cursor.at).map((entry) => entry.event);
      for (const event of pendingEvents) {
        yield event;
        cursor.at = event.sequence;
      }
      if (state.last === cursor.at) {
        await next(signal);
      }
    }
  }

  return { publish, sequence: () => state.last, subscribe };
};
