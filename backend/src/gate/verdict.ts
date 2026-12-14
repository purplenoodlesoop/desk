export type Verdict =
  | { readonly kind: "admitted" }
  | { readonly kind: "refused"; readonly reason: string };

export const admitted: Verdict = { kind: "admitted" };

export const refused = (reason: string): Verdict => ({ kind: "refused", reason });
