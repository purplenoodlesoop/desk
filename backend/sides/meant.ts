/* Where the two are meant to differ, by the story and the path of what is told.
   Whatever is not here has to be the same. */

export type Meant = { readonly why: string; readonly story: RegExp; readonly path: RegExp };

export const meant: readonly Meant[] = [
  {
    why: "a session that is held over a restart still knows its context, its servers and its tasks, and has no need to start again when it is looked at",
    story: /^lives$/u,
    path: /^\.(?:events\.last\.claudeState [^.]+|(?:events\.last\.claudeState [^.]+|answer\.body\.state)\.(?:context|mcpServers|tasks))$/u,
  },
  {
    why: "an agent's words of the last second are kept at the stop, and that the tab is kept is told by the next deskd",
    story: /^agents$/u,
    path: /^\.events\.last\.workspace $/u,
  },
];

/* A stop in the middle of a turn is where the two go apart: the old one cuts the
   turn and has it carried on, and in Kelp it goes on by itself. What each has at
   the end, by the names of its tabs. */
export const cut: Readonly<Record<"old" | "kelp", Readonly<Record<string, readonly string[]>>>> = {
  old: {
    c: [
      "userText: take a moment",
      "assistantText: Wait.",
      "assistantText: There it is.",
      "workedMs",
      "userText: take longer",
      "assistantText: Slowly.",
      "workedMs",
      "interrupted: deskd stopped during this turn.",
      "userText: deskd was restarted while this turn was running, which cut it short. Carry on from where you stopped.",
      "assistantText: Yes.",
      "workedMs",
    ],
    a: [
      "userText: hello",
      "assistantText: Good morning",
      "workedMs",
      "userText: take a moment",
      "assistantText: Wait.",
      "workedMs",
      "interrupted: deskd stopped during this turn.",
      "userText: deskd was restarted while this turn was running, which cut it short. Carry on from where you stopped.",
      "assistantText: Yes.",
      "workedMs",
    ],
    b: [
      "userText: make a file",
      "toolCall",
      "workedMs",
      "interrupted: deskd stopped during this turn.",
      "userText: deskd was restarted while this turn was running, which cut it short. Carry on from where you stopped.",
      "assistantText: Yes.",
      "workedMs",
    ],
  },
  kelp: {
    c: ["userText: take a moment", "assistantText: Wait.", "assistantText: There it is.", "workedMs", "userText: take longer", "assistantText: Slowly.", "assistantText: At last.", "workedMs"],
    a: ["userText: hello", "assistantText: Good morning", "workedMs", "userText: take a moment", "assistantText: Wait.", "assistantText: There it is.", "workedMs"],
    /* The question waits still, and takes its answer. */
    b: ["userText: make a file", "toolCall", "permission", "assistantText: It is made.", "workedMs"],
  },
};
