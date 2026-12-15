import type { SDKUserMessage } from "@anthropic-ai/claude-agent-sdk";

const imageTypes = ["image/jpeg", "image/png", "image/gif", "image/webp"] as const;

export type ImageMediaType = (typeof imageTypes)[number];

export type OutgoingImage = { readonly mediaType: ImageMediaType; readonly data: Uint8Array };

export const asImageMediaType = (value: string): ImageMediaType | undefined => imageTypes.find((type) => type === value);

export const userMessage = (
  uuid: `${string}-${string}-${string}-${string}-${string}`,
  text: string,
  images: readonly OutgoingImage[],
  priority: "now" | "next",
): SDKUserMessage => ({
  type: "user",
  uuid,
  priority,
  origin: { kind: "human" },
  parent_tool_use_id: null,
  message: {
    role: "user",
    content: [
      ...images.map((image) => ({
        type: "image" as const,
        source: { type: "base64" as const, media_type: image.mediaType, data: Buffer.from(image.data).toString("base64") },
      })),
      ...(text === "" ? [] : [{ type: "text" as const, text }]),
    ],
  },
});
