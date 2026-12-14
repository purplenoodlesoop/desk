export type Tail = {
  readonly chunks: readonly Buffer[];
  readonly size: number;
};

export const emptyTail: Tail = { chunks: [], size: 0 };

export const tailLimit = 2 * 1024 * 1024;

export const append = (tail: Tail, chunk: Buffer, limit = tailLimit): Tail => {
  const chunks = [...tail.chunks, chunk];
  const size = tail.size + chunk.length;
  if (size <= limit) {
    return { chunks, size };
  }
  const joined = Buffer.concat(chunks);
  const kept = joined.subarray(joined.length - limit);
  return { chunks: [kept], size: kept.length };
};

export const contents = (tail: Tail): Buffer => Buffer.concat(tail.chunks);
