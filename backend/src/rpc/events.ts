import type { ServiceImpl } from "@connectrpc/connect";
import type { Bus } from "../events/bus.ts";
import type { Events } from "../gen/desk/v1/events_pb.js";

export const eventsService = (bus: Bus): ServiceImpl<typeof Events> => ({
  async *subscribe(request, context) {
    for await (const event of bus.subscribe(request.afterSequence, context.signal)) {
      yield { event };
    }
  },
});
