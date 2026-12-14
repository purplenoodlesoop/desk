import { z } from "zod";

const question = z.object({
  question: z.string(),
  header: z.string().default(""),
  multiSelect: z.boolean().default(false),
  options: z.array(z.object({ label: z.string(), description: z.string().default("") })).default([]),
});

const askUserQuestion = z.object({ questions: z.array(question) });

export type AskedQuestion = z.infer<typeof question>;

export const questionsOf = (input: unknown): readonly AskedQuestion[] => {
  const parsed = askUserQuestion.safeParse(input);
  return parsed.success ? parsed.data.questions : [];
};
