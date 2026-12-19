export type Axis = "row" | "column";

export type Edge = "right" | "below" | "left" | "above";

export type Tree =
  | { readonly kind: "leaf"; readonly leaf: string }
  | {
      readonly kind: "branch";
      readonly id: string;
      readonly axis: Axis;
      readonly ratio: number;
      readonly first: Tree;
      readonly second: Tree;
    };

export const leaf = (id: string): Tree => ({ kind: "leaf", leaf: id });

export const leaves = (tree: Tree): readonly string[] =>
  tree.kind === "leaf" ? [tree.leaf] : [...leaves(tree.first), ...leaves(tree.second)];

export const branchIds = (tree: Tree): readonly string[] =>
  tree.kind === "leaf" ? [] : [tree.id, ...branchIds(tree.first), ...branchIds(tree.second)];

export const contains = (tree: Tree, id: string): boolean => leaves(tree).includes(id);

const axisOf = (edge: Edge): Axis => (edge === "right" || edge === "left" ? "row" : "column");

const newComesFirst = (edge: Edge): boolean => edge === "left" || edge === "above";

export const beside = (existing: Tree, added: string, edge: Edge, branchId: string): Tree => {
  const fresh = leaf(added);
  const [first, second] = newComesFirst(edge) ? [fresh, existing] : [existing, fresh];
  return { kind: "branch", id: branchId, axis: axisOf(edge), ratio: 0.5, first, second };
};

export const insertBeside = (
  tree: Tree,
  target: string,
  added: string,
  edge: Edge,
  branchId: string,
): Tree => {
  if (tree.kind === "leaf") {
    return tree.leaf === target ? beside(tree, added, edge, branchId) : tree;
  }
  return {
    ...tree,
    first: insertBeside(tree.first, target, added, edge, branchId),
    second: insertBeside(tree.second, target, added, edge, branchId),
  };
};

export const replaceLeaf = (tree: Tree, from: string, to: string): Tree => {
  if (tree.kind === "leaf") {
    return tree.leaf === from ? leaf(to) : tree;
  }
  return { ...tree, first: replaceLeaf(tree.first, from, to), second: replaceLeaf(tree.second, from, to) };
};

export const remove = (tree: Tree, id: string): Tree | undefined => {
  if (tree.kind === "leaf") {
    return tree.leaf === id ? undefined : tree;
  }
  const first = remove(tree.first, id);
  const second = remove(tree.second, id);
  if (first === undefined) {
    return second;
  }
  if (second === undefined) {
    return first;
  }
  return { ...tree, first, second };
};

/** The tree with only leaves in `keep`, each once (its first place). */
export const prune = (tree: Tree, keep: ReadonlySet<string>): Tree | undefined => {
  const seen = new Set<string>();
  const walk = (node: Tree): Tree | undefined => {
    if (node.kind === "leaf") {
      if (!keep.has(node.leaf) || seen.has(node.leaf)) {
        return undefined;
      }
      seen.add(node.leaf);
      return node;
    }
    const first = walk(node.first);
    const second = walk(node.second);
    if (first === undefined) {
      return second;
    }
    if (second === undefined) {
      return first;
    }
    return { ...node, first, second };
  };
  return walk(tree);
};

export const resize = (tree: Tree, branchId: string, ratio: number): Tree => {
  if (tree.kind === "leaf") {
    return tree;
  }
  return {
    ...tree,
    ratio: tree.id === branchId ? ratio : tree.ratio,
    first: resize(tree.first, branchId, ratio),
    second: resize(tree.second, branchId, ratio),
  };
};

export const neighbour = (tree: Tree, id: string): string | undefined => {
  if (tree.kind === "leaf") {
    return undefined;
  }
  if (tree.first.kind === "leaf" && tree.first.leaf === id) {
    return leaves(tree.second)[0];
  }
  if (tree.second.kind === "leaf" && tree.second.leaf === id) {
    return leaves(tree.first).at(-1);
  }
  return contains(tree.first, id) ? neighbour(tree.first, id) : neighbour(tree.second, id);
};

export const clampRatio = (ratio: number): number =>
  Number.isFinite(ratio) ? Math.min(0.95, Math.max(0.05, ratio)) : 0.5;
