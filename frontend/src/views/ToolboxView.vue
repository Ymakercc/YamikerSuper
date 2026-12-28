<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import EmptyLibrary from "../components/EmptyLibrary.vue";
import LoadError from "../components/LoadError.vue";
import { labelsById, TOOL_CATEGORIES } from "../config/library";
import { appState } from "../composables/useAppState";
import { useRouter } from "vue-router";
import { useNativeDialog } from "../composables/useDialog";
import { discourseApi, type ToolboxItem } from "../services/discourse";

const CATS = [{ id: "all", label: "全部工具" }, ...TOOL_CATEGORIES] as const;
const CAT_LABELS = labelsById(TOOL_CATEGORIES);

const router = useRouter();
const tools = ref<ToolboxItem[]>([]);
const activeCat = ref<string>("all");
const loading = ref(true);
const error = ref("");

const selectedTool = ref<ToolboxItem | null>(null);
const dialogRef = ref<HTMLDialogElement | null>(null);
const { open, close, onClose, onPointerDown, onPointerUp } =
  useNativeDialog(dialogRef);

const filtered = computed(() =>
  activeCat.value === "all"
    ? tools.value
    : tools.value.filter((t) => t.category === activeCat.value)
);

const spotlight = computed(
  () => filtered.value.find((t) => t.is_pick) || filtered.value[0] || null
);

const otherTools = computed(() =>
  filtered.value.filter((t) => t.id !== spotlight.value?.id)
);

function openTool(tool: ToolboxItem) {
  selectedTool.value = tool;
  open();
}

function goDiscussion(id: number) {
  close();
  router.push(`/t/${id}`);
}

function onTabKeydown(idx: number, e: KeyboardEvent) {
  let next: number | null = null;
  if (e.key === "ArrowRight") next = (idx + 1) % CATS.length;
  else if (e.key === "ArrowLeft") next = (idx - 1 + CATS.length) % CATS.length;
  else if (e.key === "Home") next = 0;
  else if (e.key === "End") next = CATS.length - 1;
  if (next !== null) {
    e.preventDefault();
    activeCat.value = CATS[next].id;
    const btn = (e.currentTarget as HTMLElement).parentElement?.querySelector<HTMLButtonElement>(
      `[data-cat="${CATS[next].id}"]`
    );
    btn?.focus();
  }
}

async function load() {
  loading.value = true;
  error.value = "";
  try {
    const res = await discourseApi.toolbox();
    tools.value = res.tools;
  } catch (e) {
    error.value = e instanceof Error ? e.message : "加载失败，请稍后重试";
  } finally {
    loading.value = false;
  }
}

watch(() => appState.sessionTick, load);
onMounted(load);
</script>

<template>
  <div class="mx-auto max-w-[70rem] px-5 py-8 sm:px-8 sm:py-12">
    <header class="flex flex-wrap items-end justify-between gap-4 border-b border-[var(--ys-border)] pb-6">
      <div>
        <h1 class="text-[1.75rem] font-bold tracking-[-0.03em] text-[var(--ys-ink)] sm:text-[2.125rem]">
          AI 工具箱
        </h1>
        <p class="mt-2 max-w-[58ch] text-[0.9375rem] text-[var(--ys-ink-muted)]">
          只收录 Yamiker 与社区成员亲测好用、能带来长期复利的工具。每款均直连 Discourse 实测评测与避坑讨论帖。
        </p>
      </div>
      <span class="ys-tabular text-[0.8125rem] text-[var(--ys-ink-muted)]">
        收录 {{ filtered.length }} 款精选工具
      </span>
    </header>

    <div class="ys-tablist mt-6" role="tablist" aria-label="工具分类筛选">
      <button
        v-for="(tab, idx) in CATS"
        :key="tab.id"
        type="button"
        role="tab"
        class="ys-tab"
        :data-cat="tab.id"
        :aria-selected="activeCat === tab.id"
        :tabindex="activeCat === tab.id ? 0 : -1"
        @click="activeCat = tab.id"
        @keydown="onTabKeydown(idx, $event)"
      >
        {{ tab.label }}
      </button>
    </div>

    <div v-if="loading" class="mt-8 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
      <div v-for="n in 3" :key="n" class="h-48 animate-pulse rounded-2xl bg-[var(--ys-surface-soft)]" />
    </div>

    <LoadError v-else-if="error" class="mt-8" :message="error" @retry="load" />

    <EmptyLibrary v-else-if="!filtered.length" class="mt-8" setting="收进 AI 工具箱" />

    <div v-else class="mt-8 space-y-8">
      <!-- Signature Deep Pine Curator's Pick -->
      <article v-if="spotlight" class="ys-featured-pine">
        <div class="grid items-center gap-6 md:grid-cols-[minmax(0,1fr)_auto]">
          <div>
            <div class="text-[0.8125rem] font-semibold text-[#6ee7b7]">
              主理人主力推荐 · {{ CAT_LABELS[spotlight.category] || "精选" }} · {{ spotlight.pricing }}
            </div>
            <h2 class="mt-2.5 text-[1.5rem] font-bold text-white">
              {{ spotlight.name }}
            </h2>
            <p class="mt-2.5 max-w-[60ch] text-[0.9375rem] leading-relaxed text-[#c6dfd3]">
              {{ spotlight.verdict }}
            </p>
          </div>
          <div class="flex flex-wrap items-center gap-3">
            <button
              type="button"
              class="inline-flex min-h-10 items-center justify-center rounded-full bg-[#6ee7b7] px-5 text-[0.8125rem] font-bold text-[#082519] transition-colors hover:bg-white"
              @click="openTool(spotlight)"
            >
              查看实测详情
            </button>
          </div>
        </div>
      </article>

      <!-- Subgrid-Aligned Curated Tool Cards -->
      <div class="ys-tool-grid">
        <article
          v-for="tool in otherTools"
          :key="tool.id"
          class="ys-tool-card"
        >
          <div>
            <div class="flex items-center justify-between gap-2 text-[0.8125rem]">
              <span class="font-semibold text-[var(--ys-emerald)]">
                {{ CAT_LABELS[tool.category] || tool.category }}
              </span>
              <span class="text-[var(--ys-ink-muted)]">{{ tool.pricing }}</span>
            </div>
            <h2 class="mt-2 text-[1.125rem] font-bold text-[var(--ys-ink)]">
              {{ tool.name }}
            </h2>
          </div>

          <p class="text-[0.9375rem] leading-relaxed text-[var(--ys-ink-muted)]">
            {{ tool.verdict }}
          </p>

          <div class="ys-tabular flex items-center justify-between border-t border-[var(--ys-border)] pt-3.5 text-[0.8125rem]">
            <span class="text-[var(--ys-ink-muted)]">
              {{ tool.like_count }} 赞同 · {{ tool.reply_count }} 条反馈
            </span>
            <button
              type="button"
              class="font-semibold text-[var(--ys-emerald)] hover:underline underline-offset-4"
              @click="openTool(tool)"
            >
              速览 →
            </button>
          </div>
        </article>
      </div>
    </div>

    <!-- Native <dialog> Tool Quick-View Modal -->
    <dialog
      ref="dialogRef"
      class="ys-dialog"
      closedby="any"
      aria-labelledby="ys-tool-modal-title"
      @close="onClose"
      @pointerdown="onPointerDown"
      @pointerup="onPointerUp"
    >
      <template v-if="selectedTool">
        <header class="flex items-start justify-between gap-4 border-b border-[var(--ys-border)] px-6 py-5">
          <div>
            <div class="text-[0.8125rem] font-semibold text-[var(--ys-emerald)]">
              {{ CAT_LABELS[selectedTool.category] || selectedTool.category }} · {{ selectedTool.pricing }}
            </div>
            <h1 id="ys-tool-modal-title" class="mt-1 text-[1.25rem] font-bold text-[var(--ys-ink)]">
              {{ selectedTool.name }}
            </h1>
          </div>
          <button
            type="button"
            class="inline-flex min-h-9 min-w-9 items-center justify-center rounded-full border border-[var(--ys-border)] text-[var(--ys-ink-muted)] hover:text-[var(--ys-ink)]"
            aria-label="关闭工具详情"
            autofocus
            @click="close"
          >
            ✕
          </button>
        </header>

        <div class="space-y-4 overflow-y-auto px-6 py-5 text-[0.9375rem] leading-relaxed text-[var(--ys-ink)]">
          <p class="font-medium">{{ selectedTool.verdict }}</p>
          <p v-if="selectedTool.excerpt" class="text-[var(--ys-ink-muted)]">
            {{ selectedTool.excerpt }}
          </p>
          <div
            v-if="selectedTool.external_url"
            class="rounded-xl border border-[var(--ys-border)] bg-[var(--ys-surface-soft)] px-4 py-3 text-[0.8125rem]"
          >
            <span class="text-[var(--ys-ink-muted)]">官方入口：</span>
            <a
              :href="selectedTool.external_url"
              target="_blank"
              rel="noopener noreferrer"
              class="font-medium text-[var(--ys-emerald)] underline-offset-4 hover:underline"
            >
              {{ selectedTool.external_url }}
            </a>
          </div>
        </div>

        <footer class="flex flex-wrap items-center justify-between gap-3 border-t border-[var(--ys-border)] bg-[var(--ys-surface-soft)] px-6 py-4">
          <span class="ys-tabular text-[0.8125rem] text-[var(--ys-ink-muted)]">
            {{ selectedTool.like_count }} 赞同 · {{ selectedTool.reply_count }} 条成员评价
          </span>
          <button
            type="button"
            class="ys-pill-pine"
            @click="goDiscussion(selectedTool.id)"
          >
            进入完整评测讨论帖
          </button>
        </footer>
      </template>
    </dialog>
  </div>
</template>
