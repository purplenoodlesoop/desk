export type Attachment = {
  readonly mediaType: string;
  readonly file: string;
};

export type Queued = {
  readonly id: string;
  readonly text: string;
  readonly images: readonly Attachment[];
};

export type Queue = readonly Queued[];

export const enqueue = (queue: Queue, message: Queued): Queue => [...queue, message];

export const edit = (queue: Queue, id: string, text: string): Queue =>
  queue.map((message) => (message.id === id ? { ...message, text } : message));

export const drop = (queue: Queue, id: string): Queue => queue.filter((message) => message.id !== id);

export const reorder = (queue: Queue, ids: readonly string[]): Queue | undefined => {
  const complete =
    ids.length === queue.length &&
    new Set(ids).size === ids.length &&
    queue.every((message) => ids.includes(message.id));
  return complete ? ids.flatMap((id) => queue.filter((message) => message.id === id)) : undefined;
};

export const takeHead = (queue: Queue): readonly [Queued | undefined, Queue] => [queue[0], queue.slice(1)];

export const has = (queue: Queue, id: string): boolean => queue.some((message) => message.id === id);
