/** The sections of the wiki and the toolbox. The plugin accepts the same ids. */
export const WIKI_TRACKS = [
  { id: "mindset", label: "AI 思维入门" },
  { id: "study", label: "学习与科研实战" },
  { id: "dev", label: "编程与工程进阶" },
] as const;

export const TOOL_CATEGORIES = [
  { id: "coding", label: "编程开发" },
  { id: "research", label: "写作与科研" },
  { id: "efficiency", label: "效率与架构" },
] as const;

export function labelsById(items: ReadonlyArray<{ id: string; label: string }>): Record<string, string> {
  return Object.fromEntries(items.map((i) => [i.id, i.label]));
}
