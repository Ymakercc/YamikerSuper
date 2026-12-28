<script setup lang="ts">
import { ref, watch } from "vue";
import { useRouter } from "vue-router";
import { appState } from "../composables/useAppState";
import { useNativeDialog } from "../composables/useDialog";
import { discourseApi, type SearchResultTopic } from "../services/discourse";

const router = useRouter();
const dialogRef = ref<HTMLDialogElement | null>(null);
const { open, close, onClose, onPointerDown, onPointerUp } =
  useNativeDialog(dialogRef);

const query = ref("");
const results = ref<SearchResultTopic[]>([]);
const searching = ref(false);
const hasSearched = ref(false);
const errorMsg = ref("");

watch(
  () => appState.searchModalTick,
  () => {
    open();
  }
);

async function runSearch() {
  const term = query.value.trim();
  if (!term) return;
  searching.value = true;
  hasSearched.value = true;
  errorMsg.value = "";
  try {
    const res = await discourseApi.search(term);
    results.value = res.topics || [];
  } catch (e) {
    results.value = [];
    errorMsg.value = e instanceof Error ? e.message : "搜索失败，请稍后重试";
  } finally {
    searching.value = false;
  }
}

function goTopic(id: number) {
  close();
  router.push(`/t/${id}`);
}
</script>

<template>
  <dialog
    ref="dialogRef"
    class="ys-dialog"
    closedby="any"
    aria-labelledby="ys-search-title"
    @close="onClose"
    @pointerdown="onPointerDown"
    @pointerup="onPointerUp"
  >
    <header class="border-b border-[var(--ys-border)] px-6 py-4">
      <div class="flex items-center justify-between gap-3">
        <h1 id="ys-search-title" class="text-[1.125rem] font-bold text-[var(--ys-ink)]">
          搜索 YamikerSuper
        </h1>
        <button
          type="button"
          class="inline-flex min-h-9 min-w-9 items-center justify-center rounded-full border border-[var(--ys-border)] text-[var(--ys-ink-muted)] hover:text-[var(--ys-ink)]"
          aria-label="关闭搜索弹窗"
          @click="close"
        >
          ✕
        </button>
      </div>

      <form class="mt-3 flex gap-2" @submit.prevent="runSearch">
        <label for="ys-global-search" class="ys-sr-only">输入搜索关键词</label>
        <input
          id="ys-global-search"
          v-model="query"
          type="search"
          autofocus
          placeholder="搜索 AI 思维、论文工作流、工具评测..."
          class="flex-1 min-h-10 rounded-full border border-[var(--ys-border)] bg-[var(--ys-canvas)] px-4 py-2 text-[0.9375rem] text-[var(--ys-ink)]"
        />
        <button type="submit" class="ys-pill-pine" :disabled="searching">
          {{ searching ? "搜索中" : "搜索" }}
        </button>
      </form>
    </header>

    <div class="max-h-[22rem] overflow-y-auto px-6 py-4" style="overscroll-behavior: contain">
      <div v-if="results.length" class="divide-y divide-[var(--ys-border)]">
        <button
          v-for="item in results"
          :key="item.id"
          type="button"
          class="block w-full py-3 text-left transition-colors hover:text-[var(--ys-emerald)]"
          @click="goTopic(item.id)"
        >
          <div class="text-[0.9375rem] font-semibold text-inherit">{{ item.title }}</div>
          <div class="ys-tabular mt-0.5 text-[0.8125rem] text-[var(--ys-ink-muted)]">
            {{ item.posts_count }} 条楼层
          </div>
        </button>
      </div>
      <p v-else-if="errorMsg" role="alert" class="py-8 text-center text-[0.9375rem] text-[var(--ys-ink)]">
        {{ errorMsg }}
      </p>
      <p
        v-else-if="hasSearched && !searching"
        class="py-8 text-center text-[0.9375rem] text-[var(--ys-ink-muted)]"
      >
        没有找到匹配的主题，试试其他关键词（如“论文”、“AI 思维”、“工具”）。
      </p>
      <p
        v-else
        class="py-8 text-center text-[0.8125rem] text-[var(--ys-ink-muted)]"
      >
        直连 Discourse 全文检索引擎，支持检索讨论帖、知识库与工具评测。
      </p>
    </div>

    <div class="border-t border-[var(--ys-border)] bg-[var(--ys-surface-soft)] px-6 py-3 text-[0.8125rem] text-[var(--ys-ink-muted)]">
      按 Esc 键可随时关闭
    </div>
  </dialog>
</template>
