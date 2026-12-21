import { createServer as createHttp1, type IncomingMessage, type Server as Http1Server, type ServerResponse } from "node:http";
import { createServer as createHttp2, type Http2Server, type Http2ServerRequest, type Http2ServerResponse } from "node:http2";
import type { Server, Socket } from "node:net";

type Handler = (request: IncomingMessage | Http2ServerRequest, response: ServerResponse | Http2ServerResponse) => void;

/**
 * The two kinds of listener deskd serves the same API on: HTTP/2 for the app,
 * which speaks gRPC, and HTTP/1.1 for programs in other languages, which speak
 * the API's Connect JSON. [admits] decides who may connect.
 */
export const listener = (protocol: "http2" | "http1", handler: Handler, admits: (socket: Socket) => boolean): Server => {
  const server: Http2Server | Http1Server = protocol === "http2" ? createHttp2(handler) : createHttp1(handler);
  server.on("connection", (socket: Socket) => {
    if (!admits(socket)) {
      socket.destroy();
    }
  });
  return server;
};

/** Whether a peer's address is one of [peers], however the socket writes it. */
export const isPeer = (peers: ReadonlySet<string>, address: string | undefined): boolean =>
  address !== undefined && peers.has(address.replace(/^::ffff:/u, ""));
