export type Channel<T> = {
  readonly push: (value: T) => void;
  readonly end: () => void;
  readonly values: AsyncIterable<T>;
};

export const createChannel = <T>(): Channel<T> => {
  const controls: { controller?: ReadableStreamDefaultController<T>; open: boolean } = { open: true };
  const values = new ReadableStream<T>({
    start: (controller) => {
      controls.controller = controller;
    },
  });
  return {
    push: (value) => {
      if (controls.open) {
        controls.controller?.enqueue(value);
      }
    },
    end: () => {
      if (controls.open) {
        controls.open = false;
        controls.controller?.close();
      }
    },
    values,
  };
};
