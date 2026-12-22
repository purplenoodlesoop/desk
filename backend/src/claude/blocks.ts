import { z } from "zod";

const textBlock = z.object({ type: z.literal("text"), text: z.string() });

const thinkingBlock = z.object({ type: z.literal("thinking"), thinking: z.string() });

const toolUseBlock = z.object({
  type: z.enum(["tool_use", "server_tool_use", "mcp_tool_use"]),
  id: z.string(),
  name: z.string(),
  input: z.unknown(),
});

const resultPart = z.looseObject({ type: z.string(), text: z.string().optional() });

const toolResultBlock = z.object({
  type: z.literal("tool_result"),
  tool_use_id: z.string(),
  content: z.union([z.string(), z.array(resultPart)]).optional(),
  is_error: z.boolean().optional(),
});

const imageBlock = z.object({
  type: z.literal("image"),
  source: z.looseObject({ type: z.string(), media_type: z.string().optional(), data: z.string().optional() }).optional(),
});

const block = z.discriminatedUnion("type", [textBlock, thinkingBlock, toolUseBlock, toolResultBlock, imageBlock]);

export type Block = z.infer<typeof block>;

export const blocksOf = (content: unknown): readonly Block[] => {
  if (typeof content === "string") {
    return [{ type: "text", text: content }];
  }
  if (!Array.isArray(content)) {
    return [];
  }
  return content.flatMap((each: unknown) => {
    const parsed = block.safeParse(each);
    return parsed.success ? [parsed.data] : [];
  });
};

const apiMessage = z.looseObject({
  id: z.string().optional(),
  role: z.string().optional(),
  model: z.string().optional(),
  content: z.unknown(),
});

export type ApiMessage = z.infer<typeof apiMessage>;

export const apiMessageOf = (message: unknown): ApiMessage | undefined => {
  const parsed = apiMessage.safeParse(message);
  return parsed.success ? parsed.data : undefined;
};

export const resultText = (content: Extract<Block, { type: "tool_result" }>["content"]): string => {
  if (content === undefined) {
    return "";
  }
  if (typeof content === "string") {
    return content;
  }
  return content.map((part) => part.text ?? `[${part.type}]`).join("\n");
};

const editPatch = z.object({
  structuredPatch: z.array(
    z.object({
      oldStart: z.number(),
      oldLines: z.number(),
      newStart: z.number(),
      newLines: z.number(),
      lines: z.array(z.string()),
    }),
  ),
  filePath: z.string().optional(),
});

export type Patch = z.infer<typeof editPatch>;

export const patchOf = (toolUseResult: unknown): Patch | undefined => {
  const parsed = editPatch.safeParse(toolUseResult);
  return parsed.success ? parsed.data : undefined;
};

const stringField = (input: unknown, field: string): string | undefined => {
  const parsed = z.looseObject({ [field]: z.string() }).safeParse(input);
  return parsed.success ? parsed.data[field] : undefined;
};

export const field = stringField;
