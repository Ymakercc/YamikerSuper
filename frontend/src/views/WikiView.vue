<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import EmptyLibrary from "../components/EmptyLibrary.vue";
import LoadError from "../components/LoadError.vue";
import { labelsById, WIKI_TRACKS } from "../config/library";
import { appState } from "../composables/useAppState";
import { discourseApi, type WikiGuide } from "../services/discourse";

const TRACKS = [{ id: "all", label: "全部指南" }, ...WIKI_TRACKS] as const;
const TRACK_LABELS = labelsById(WIKI_TRACKS);

const guides = ref<WikiGuide[]>([]);
const activeTrack = ref<string>("all");
const loading = ref(true);
const error = ref("");

const filtered = computed(() =>
  activeTrack.value === "all"
    ? guides.value
    : guides.value.filter((g) => g.track === activeTrack.value)
);

const leadGuide = computed(() => filtered.value[0] || null);
const restGuides = computed(() => filtered.value.slice(1));

function onTabKeydown(idx: number, e: KeyboardEvent) {
  let next: number | null = null;
  if (e.key === "ArrowRight") next = (idx + 1) % TRACKS.length;
  else if (e.key === "ArrowLeft") next = (idx - 1 + TRACKS.length) % TRACKS.length;
  else if (e.key === "Home") next = 0;
  else if (e.key === "End") next = TRACKS.length - 1;
  if (next !== null) {
    e.preventDefault();
    activeTrack.value = TRACKS[next].id;
    const btn = (e.currentTarget as HTMLElement).parentElement?.querySelector<HTMLButtonElement>(
      `[data-track="${TRACKS[next].id}"]`
    );
    btn?.focus();
  }
}

async function load() {
  loading.value = true;
  error.value = "";
  try {
    const res = await discourseApi.wiki();
    guides.value = res.guides;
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
          结构化知识库
        </h1>
        <p class="mt-2 max-w-[58ch] text-[0.9375rem] text-[var(--ys-ink-muted)]">
          将高频 AI 思维方法、科研写作工作流与编程协作经验沉淀为常青手册，按阶段循序渐进阅读。
        </p>
      </div>
      <span class="ys-tabular text-[0.8125rem] text-[var(--ys-ink-muted)]">
        共 {{ filtered.length }} 篇手册
      </span>
    </header>

    <div class="ys-tablist mt-6" role="tablist" aria-label="知识库主题筛选">
      <button
        v-for="(tab, idx) in TRACKS"
        :key="tab.id"
        type="button"
        role="tab"
        class="ys-tab"
        :data-track="tab.id"
        :aria-selected="activeTrack === tab.id"
        :tabindex="activeTrack === tab.id ? 0 : -1"
        @click="activeTrack = tab.id"
        @keydown="onTabKeydown(idx, $event)"
      >
        {{ tab.label }}
      </button>
    </div>

    <div v-if="loading" class="mt-8 space-y-4">
      <div class="h-44 animate-pulse rounded-2xl bg-[var(--ys-surface-soft)]" />
      <div class="h-24 animate-pulse rounded-xl bg-[var(--ys-surface-soft)]" />
    </div>

    <LoadError v-else-if="error" class="mt-8" :message="error" @retry="load" />

    <EmptyLibrary v-else-if="!filtered.length" class="mt-8" setting="收进知识库" />

    <div v-else class="mt-8 grid items-start gap-8 lg:grid-cols-[minmax(0,0.85fr)_minmax(0,1.15fr)] lg:gap-12">
      <!-- Lead Guide in Signature Deep Pine -->
      <RouterLink
        v-if="leadGuide"
        :to="`/t/${leadGuide.id}`"
        class="ys-featured-pine"
      >
        <div>
          <div class="text-[0.8125rem] font-semibold text-[#6ee7b7]">
            推荐先读 · {{ TRACK_LABELS[leadGuide.track] || "核心手册" }}
          </div>
          <h2 class="mt-3 text-[1.375rem] font-bold leading-snug text-white">
            {{ leadGuide.title }}
          </h2>
          <p class="mt-3 text-[0.9375rem] leading-relaxed text-[#c6dfd3]">
            {{ leadGuide.excerpt }}
          </p>
        </div>

        <div class="ys-tabular flex items-center justify-between border-t border-white/15 pt-4 text-[0.8125rem] text-[#a9cbbd]">
          <span>{{ leadGuide.author_name }} · {{ leadGuide.read_minutes }} 分钟阅读</span>
          <span class="font-semibold text-[#6ee7b7]">开始阅读 →</span>
        </div>
      </RouterLink>

      <!-- Structured Numbered Monograph Ledger -->
      <div class="min-w-0">
        <RouterLink
          v-for="(g, i) in restGuides"
          :key="g.id"
          :to="`/t/${g.id}`"
          class="ys-ledger-row"
        >
          <div class="grid grid-cols-[2.25rem_minmax(0,1fr)] items-baseline gap-3">
            <span class="ys-tabular text-[0.9375rem] font-bold text-[var(--ys-emerald)]">
              {{ String(i + 2).padStart(2, "0") }}
            </span>
            <div class="min-w-0">
              <div class="text-[0.8125rem] font-medium text-[var(--ys-ink-muted)]">
                {{ TRACK_LABELS[g.track] || "指南" }} · {{ g.read_minutes }} 分钟阅读
              </div>
              <h3 class="ys-ledger-title mt-1 text-[1.0625rem] font-bold text-[var(--ys-ink)] transition-colors">
                {{ g.title }}
              </h3>
              <p class="mt-1 line-clamp-2 text-[0.9375rem] text-[var(--ys-ink-muted)]">
                {{ g.excerpt }}
              </p>
            </div>
          </div>
        </RouterLink>
      </div>
    </div>
  </div>
</template>
