<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import LoadError from "../components/LoadError.vue";
import { announce, appState, openComposerDialog } from "../composables/useAppState";
import {
  discourseApi,
  formatRelativeDate,
  resolveAvatar,
  type SpaceItem,
  type TopicSummary,
} from "../services/discourse";

const route = useRoute();
const router = useRouter();

const topics = ref<TopicSummary[]>([]);
const sort = ref<"latest" | "top">("latest");
const loading = ref(true);
const loadingMore = ref(false);
const error = ref("");
const total = ref(0);
const hasMore = ref(false);
let page = 0;
let requestId = 0;

const activeSpaceSlug = computed(() =>
  typeof route.params.space === "string" && route.params.space
    ? route.params.space
    : "all"
);

const activeSpaceObj = computed(() =>
  appState.spaces.find((s) => s.slug === activeSpaceSlug.value) || null
);

const groupedSpaces = computed(() => {
  const map = new Map<string, SpaceItem[]>();
  for (const sp of appState.spaces) {
    if (!map.has(sp.group)) map.set(sp.group, []);
    map.get(sp.group)!.push(sp);
  }
  return Array.from(map.entries()).map(([group, items]) => ({ group, items }));
});

async function loadTopics() {
  // A slower, older request must not replace the space that was selected last.
  const current = ++requestId;
  loading.value = true;
  loadingMore.value = false;
  error.value = "";
  try {
    const res = await discourseApi.feed(activeSpaceSlug.value, sort.value);
    if (current !== requestId) return;
    page = 0;
    topics.value = res.topics;
    total.value = res.total;
    hasMore.value = res.has_more;
  } catch (e) {
    if (current !== requestId) return;
    error.value = e instanceof Error ? e.message : "加载讨论失败";
  } finally {
    if (current === requestId) loading.value = false;
  }
}

async function loadMore() {
  const current = requestId;
  loadingMore.value = true;
  try {
    const res = await discourseApi.feed(activeSpaceSlug.value, sort.value, page + 1);
    if (current !== requestId) return;
    page += 1;
    // New posts shift the pages, so a topic can come back a second time.
    const known = new Set(topics.value.map((t) => t.id));
    topics.value.push(...res.topics.filter((t) => !known.has(t.id)));
    total.value = res.total;
    hasMore.value = res.has_more;
  } catch (e) {
    if (current === requestId) announce(e instanceof Error ? e.message : "加载更多失败", "error");
  } finally {
    if (current === requestId) loadingMore.value = false;
  }
}

function selectSpace(slug: string) {
  if (slug === "all") router.push("/community");
  else router.push(`/community/${slug}`);
}

function onSortKeydown(e: KeyboardEvent) {
  if (e.key === "ArrowLeft" || e.key === "ArrowRight") {
    e.preventDefault();
    sort.value = sort.value === "latest" ? "top" : "latest";
  }
}

watch([activeSpaceSlug, sort, () => appState.sessionTick], loadTopics);
onMounted(loadTopics);
</script>

<template>
  <div class="mx-auto max-w-[70rem] px-5 py-8 sm:px-8 sm:py-12">
    <header class="flex flex-wrap items-end justify-between gap-4 border-b border-[var(--ys-border)] pb-6">
      <div>
        <h1 class="text-[1.75rem] font-bold tracking-[-0.03em] text-[var(--ys-ink)] sm:text-[2.125rem]">
          {{ activeSpaceObj ? activeSpaceObj.name : "讨论广场" }}
        </h1>
        <p class="mt-2 max-w-[58ch] text-[0.9375rem] text-[var(--ys-ink-muted)]">
          {{
            activeSpaceObj
              ? activeSpaceObj.description
              : "围绕 AI 思维拆解、工具使用工作流、学生作品展示与排坑互助的开放讨论空间。"
          }}
        </p>
      </div>
      <button
        type="button"
        class="ys-pill-pine"
        @click="openComposerDialog(activeSpaceObj?.id)"
      >
        发布新讨论
      </button>
    </header>

    <!-- Small screens: one row of spaces, so that the topics come first -->
    <nav aria-label="社区空间" class="ys-chip-row mt-5 lg:hidden">
      <RouterLink to="/community" class="ys-chip" :data-active="activeSpaceSlug === 'all'">全部动态</RouterLink>
      <RouterLink
        v-for="sp in appState.spaces"
        :key="sp.id"
        :to="`/community/${sp.slug}`"
        class="ys-chip"
        :data-active="activeSpaceSlug === sp.slug"
      >
        {{ sp.name }}
      </RouterLink>
    </nav>

    <div class="mt-5 grid items-start gap-10 lg:mt-8 lg:grid-cols-[14.5rem_minmax(0,1fr)]">
      <!-- Clean Unboxed Left Space Navigation -->
      <aside aria-label="社区空间分组" class="hidden space-y-6 lg:sticky lg:top-24 lg:block">
        <div>
          <button
            type="button"
            class="flex w-full items-center justify-between rounded-lg px-3 py-2 text-left text-[0.9375rem] transition-colors"
            :class="
              activeSpaceSlug === 'all'
                ? 'bg-[var(--ys-emerald-soft)] font-semibold text-[var(--ys-emerald)]'
                : 'text-[var(--ys-ink)] hover:bg-[var(--ys-surface-soft)]'
            "
            @click="selectSpace('all')"
          >
            <span>全部动态</span>
            <span class="ys-tabular text-[0.8125rem] opacity-75">{{ appState.stats.discussions }}</span>
          </button>
        </div>

        <div v-for="grp in groupedSpaces" :key="grp.group" class="space-y-1">
          <div class="px-3 pb-1 text-[0.8125rem] font-semibold text-[var(--ys-ink-muted)]">
            {{ grp.group }}
          </div>
          <ul class="m-0 list-none space-y-0.5 p-0">
            <li v-for="sp in grp.items" :key="sp.id">
              <button
                type="button"
                class="flex w-full items-center justify-between rounded-lg px-3 py-2 text-left text-[0.875rem] transition-colors"
                :class="
                  activeSpaceSlug === sp.slug
                    ? 'bg-[var(--ys-emerald-soft)] font-semibold text-[var(--ys-emerald)]'
                    : 'text-[var(--ys-ink)] hover:bg-[var(--ys-surface-soft)]'
                "
                @click="selectSpace(sp.slug)"
              >
                <span class="truncate">{{ sp.name }}</span>
                <span class="ys-tabular ml-2 shrink-0 text-[0.8125rem] opacity-70">{{ sp.topic_count }}</span>
              </button>
            </li>
          </ul>
        </div>
      </aside>

      <!-- Main Open Hairline Ledger -->
      <div class="min-w-0">
        <div class="mb-4 flex items-center justify-between gap-4">
          <div class="ys-tablist" role="tablist" aria-label="排序方式">
            <button
              type="button"
              role="tab"
              class="ys-tab"
              :aria-selected="sort === 'latest'"
              :tabindex="sort === 'latest' ? 0 : -1"
              @click="sort = 'latest'"
              @keydown="onSortKeydown"
            >
              最新发布
            </button>
            <button
              type="button"
              role="tab"
              class="ys-tab"
              :aria-selected="sort === 'top'"
              :tabindex="sort === 'top' ? 0 : -1"
              @click="sort = 'top'"
              @keydown="onSortKeydown"
            >
              最多赞同
            </button>
          </div>

          <span class="ys-tabular text-[0.8125rem] text-[var(--ys-ink-muted)]">
            {{ total }} 篇主题
          </span>
        </div>

        <div v-if="loading" class="space-y-4">
          <div
            v-for="n in 4"
            :key="n"
            class="h-24 animate-pulse rounded-xl bg-[var(--ys-surface-soft)]"
          />
        </div>

        <LoadError v-else-if="error" :message="error" @retry="loadTopics" />

        <div v-else-if="topics.length">
          <RouterLink
            v-for="item in topics"
            :key="item.id"
            :to="`/t/${item.id}`"
            class="ys-ledger-row ys-stream-wrap"
          >
            <div class="flex items-start justify-between gap-4">
              <div class="min-w-0 flex-1">
                <div class="mb-1.5 flex flex-wrap items-center gap-2 text-[0.8125rem] text-[var(--ys-ink-muted)]">
                  <span class="font-semibold text-[var(--ys-emerald)]">{{ item.category_name }}</span>
                  <span aria-hidden="true">·</span>
                  <span class="inline-flex items-center gap-1.5 text-[var(--ys-ink)]">
                    <img
                      v-if="item.author_avatar"
                      :src="resolveAvatar(item.author_avatar, 48)"
                      alt=""
                      class="h-4 w-4 rounded-full object-cover"
                      loading="lazy"
                    />
                    {{ item.author_name }}
                  </span>
                  <span aria-hidden="true">·</span>
                  <span class="ys-tabular">{{ formatRelativeDate(item.created_at) }}</span>
                  <span class="ys-tabular sm:hidden">· {{ item.reply_count }} 回复</span>
                </div>

                <h2 class="ys-ledger-title text-[1.125rem] font-bold leading-snug text-[var(--ys-ink)] transition-colors">
                  {{ item.title }}
                </h2>

                <p
                  v-if="item.excerpt"
                  class="mt-1.5 line-clamp-2 max-w-[65ch] text-[0.9375rem] text-[var(--ys-ink-muted)]"
                >
                  {{ item.excerpt }}
                </p>
              </div>

              <div class="ys-tabular hidden shrink-0 flex-col items-end gap-1 pt-1 text-[0.8125rem] text-[var(--ys-ink-muted)] sm:flex">
                <span>{{ item.like_count }} 赞同</span>
                <span>{{ item.reply_count }} 回复</span>
              </div>
            </div>
          </RouterLink>

          <div v-if="hasMore" class="mt-6 text-center">
            <button type="button" class="ys-pill-outline" :disabled="loadingMore" @click="loadMore">
              {{ loadingMore ? "加载中..." : "加载更多" }}
            </button>
          </div>
        </div>

        <div
          v-else
          class="rounded-2xl border border-dashed border-[var(--ys-border-strong)] p-10 text-center"
        >
          <p class="text-[0.9375rem] text-[var(--ys-ink-muted)]">当前板块还没有帖子，来发第一篇吧。</p>
          <button
            type="button"
            class="ys-pill-pine mt-4"
            @click="openComposerDialog(activeSpaceObj?.id)"
          >
            发布第一篇讨论
          </button>
        </div>
      </div>
    </div>
  </div>
</template>
