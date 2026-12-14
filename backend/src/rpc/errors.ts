import { Code, ConnectError, type Interceptor } from "@connectrpc/connect";
import { describe, type Log } from "../host/log.ts";
import { RefusedError, type RefusalCode } from "../refused.ts";

const codeOf = (code: RefusalCode): Code => {
  switch (code) {
    case "notFound": {
      return Code.NotFound;
    }
    case "invalid": {
      return Code.InvalidArgument;
    }
    case "failedPrecondition": {
      return Code.FailedPrecondition;
    }
  }
};

export const refusals =
  (log: Log): Interceptor =>
  (next) =>
  async (request) => {
    try {
      return await next(request);
    } catch (error) {
      if (error instanceof RefusedError) {
        throw new ConnectError(error.message, codeOf(error.code));
      }
      if (error instanceof ConnectError) {
        throw error;
      }
      log(`${request.method.name} failed: ${describe(error)}`);
      throw new ConnectError(describe(error), Code.Internal);
    }
  };
