import { z } from "zod";

export type TaskStatus = "pending" | "in_progress" | "completed";

export type Task = {
  readonly id: string;
  readonly content: string;
  readonly status: TaskStatus;
  readonly activeForm?: string;
};

export type Tasks = readonly Task[];

const status = z.enum(["pending", "in_progress", "completed"]);

const todoWrite = z.object({
  todos: z.array(z.object({ content: z.string(), status, activeForm: z.string().optional() })),
});

const taskCreate = z.object({ subject: z.string(), activeForm: z.string().optional() });

const taskCreated = z.object({ task: z.object({ id: z.string() }) });

const taskUpdate = z.object({
  taskId: z.string(),
  subject: z.string().optional(),
  status: z.union([status, z.literal("deleted")]).optional(),
  activeForm: z.string().optional(),
});

export const onToolCall = (tasks: Tasks, name: string, input: unknown): Tasks => {
  if (name === "TodoWrite") {
    const parsed = todoWrite.safeParse(input);
    return parsed.success
      ? parsed.data.todos.map((todo, index) => ({
          id: String(index + 1),
          content: todo.content,
          status: todo.status,
          ...(todo.activeForm === undefined ? {} : { activeForm: todo.activeForm }),
        }))
      : tasks;
  }
  if (name === "TaskUpdate") {
    const parsed = taskUpdate.safeParse(input);
    if (!parsed.success) {
      return tasks;
    }
    const { taskId, subject, status: next, activeForm } = parsed.data;
    return next === "deleted"
      ? tasks.filter((task) => task.id !== taskId)
      : tasks.map((task) =>
          task.id === taskId
            ? {
                ...task,
                content: subject ?? task.content,
                status: next ?? task.status,
                ...(activeForm === undefined ? {} : { activeForm }),
              }
            : task,
        );
  }
  return tasks;
};

export const onToolResult = (tasks: Tasks, name: string, input: unknown, structured: unknown): Tasks => {
  if (name !== "TaskCreate") {
    return tasks;
  }
  const created = taskCreate.safeParse(input);
  if (!created.success) {
    return tasks;
  }
  const result = taskCreated.safeParse(structured);
  const id = result.success ? result.data.task.id : String(tasks.length + 1);
  const { subject, activeForm } = created.data;
  return [
    ...tasks.filter((task) => task.id !== id),
    { id, content: subject, status: "pending", ...(activeForm === undefined ? {} : { activeForm }) },
  ];
};
