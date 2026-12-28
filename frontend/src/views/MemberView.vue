<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { useRoute } from "vue-router";
import LoadError from "../components/LoadError.vue";
import { DISCOURSE_URL } from "../config/discourse";
import { announce, appState } from "../composables/useAppState";
import {
  discourseApi,
  formatRelativeDate,
  resolveAvatar,
  type MemberEntry,
  type MemberProfile,
  type MemberStats,
} from "../services/discourse";

const route = useRoute();
const username = computed(() => String(route.params.username));
const isSelf = computed(
  () => username.value.toLowerCase() === appState.currentUser?.username.toLowerCase()
);

type Tab = "topics" | "replies" | "bookmarks";
const tabs = computed(() => [
  { id: "topics" as Tab, label: "主题" },
  { id: "replies" as Tab, label: "回复" },
  ...(isSelf.value ? [{ id: "bookmarks" as Tab, label: "我的收藏" }] : []),
]);
const activeTab = computed<Tab>(
  () => tabs.value.find((t) => t.id === route.query.tab)?.id ?? "topics"
);

const profile = ref<MemberProfile | null>(null);
const stats = ref<MemberStats | null>(null);
const loading = ref(true);
const error = ref("");

const entries = ref<MemberEntry[]>([]);
const listLoading = ref(true);
const listError = ref("");
const more = ref(false);
const loadingMore = ref(false);
let page = 0;
let profileRequest = 0;
let listRequest = 0;

async function loadProfile() {
  const current = ++profileRequest;
  loading.value = true;
  error.value = "";
  stats.value = null;
  try {
    const user = await discourseApi.member(username.value);
    if (current !== profileRequest) return;
    profile.value = user;
    document.title = `${user.name || user.username} | YamikerSuper`;
    if (!user.profile_hidden) {
      // The numbers are optional: Discourse can hide them from visitors.
      discourseApi.memberStats(username.value).then(
        (s) => current === profileRequest && (stats.value = s),
        () => {}
      );
    }
  } catch (e) {
    if (current === profileRequest) error.value = e instanceof Error ? e.message : "加载成员资料失败";
  } finally {
    if (current === profileRequest) loading.value = false;
  }
}

function fetchEntries(p: number) {
  if (activeTab.value === "bookmarks") return discourseApi.memberBookmarks(username.value, p);
  if (activeTab.value === "replies") return discourseApi.memberReplies(username.value, p);
  return discourseApi.memberTopics(username.value, p);
}

async function loadEntries() {
  const current = ++listRequest;
  listLoading.value = true;
  loadingMore.value = false;
  listError.value = "";
  page = 0;
  try {
    const res = await fetchEntries(0);
    if (current !== listRequest) return;
    entries.value = res.entries;
    more.value = res.more;
  } catch (e) {
    if (current === listRequest) listError.value = e instanceof Error ? e.message : "加载失败";
  } finally {
    if (current === listRequest) listLoading.value = false;
  }
}

async function loadMore() {
  const current = listRequest;
  loadingMore.value = true;
  try {
    const res = await fetchEntries(page + 1);
    if (current !== listRequest) return;
    page += 1;
    const known = new Set(entries.value.map((e) => e.key));
    entries.value.push(...res.entries.filter((e) => !known.has(e.key)));
    more.value = res.more;
  } catch (e) {
    if (current === listRequest) announce(e instanceof Error ? e.message : "加载更多失败", "error");
  } finally {
    if (current === listRequest) loadingMore.value = false;
  }
}

watch([username, () => appState.sessionTick], loadProfile);
watch([username, activeTab, () => appState.sessionTick], loadEntries);
onMounted(() => {
  loadProfile();
  loadEntries();
});
</script>

<template>
  <div class="mx-auto max-w-[50rem] px-5 py-8 sm:px-8 sm:py-12">
    <div v-if="loading" class="h-28 animate-pulse rounded-xl bg-[var(--ys-surface-soft)]" />
    <LoadError v-else-if="error" :message="error" @retry="loadProfile" />
    <template v-else-if="profile">
      <header class="flex flex-wrap items-start gap-5">
        <img :src="resolveAvatar(profile.avatar_template, 144)" alt="" class="h-18 w-18 rounded-full object-cover" />
        <div class="min-w-0 flex-1">
          <h1 class="text-[1.625rem] font-bold leading-tight tracking-[-0.03em]">
            {{ profile.name || profile.username }}
          </h1>
          <p class="mt-1 text-[0.8125rem] text-[var(--ys-ink-muted)]">
            @{{ profile.username }}
            <template v-if="profile.title"> · {{ profile.title }}</template>
            <template v-if="profile.location"> · {{ profile.location }}</template>
          </p>
          <div v-if="profile.bio_cooked" class="ys-prose mt-2" v-html="profile.bio_cooked" />
          <a
            v-if="profile.website"
            :href="profile.website"
            target="_blank"
            rel="noopener noreferrer nofollow ugc"
            class="mt-1 inline-block text-[0.875rem] text-[var(--ys-emerald)]"
          >
            {{ profile.website_name || profile.website }}
          </a>
          <p v-if="stats" class="ys-tabular mt-3 flex flex-wrap gap-x-5 gap-y-1 text-[0.8125rem] text-[var(--ys-ink-muted)]">
            <span>{{ stats.topic_count }} 篇主题</span>
            <span>{{ stats.post_count }} 条回复</span>
            <span>获得 {{ stats.likes_received }} 次赞同</span>
            <span>到访 {{ stats.days_visited }} 天</span>
          </p>
        </div>
        <a
          v-if="isSelf"
          :href="`${DISCOURSE_URL}/u/${encodeURIComponent(profile.username)}/preferences/account`"
          class="ys-pill-outline"
        >
          编辑资料
        </a>
      </header>

      <p v-if="profile.profile_hidden" class="py-16 text-center text-[var(--ys-ink-muted)]">
        这位成员的资料暂时不公开。
      </p>
      <template v-else>
        <nav class="ys-tablist mt-8" aria-label="成员内容">
          <RouterLink
            v-for="tab in tabs"
            :key="tab.id"
            :to="{ query: tab.id === 'topics' ? {} : { tab: tab.id } }"
            replace
            class="ys-tab no-underline"
            :aria-selected="activeTab === tab.id"
            :aria-current="activeTab === tab.id ? 'page' : undefined"
          >
            {{ tab.label }}
          </RouterLink>
        </nav>

        <div v-if="listLoading" class="mt-6 space-y-3">
          <div v-for="n in 3" :key="n" class="h-16 animate-pulse rounded-lg bg-[var(--ys-surface-soft)]" />
        </div>
        <LoadError v-else-if="listError" class="mt-6" :message="listError" @retry="loadEntries" />
        <p v-else-if="!entries.length" class="py-16 text-center text-[var(--ys-ink-muted)]">
          {{ activeTab === "bookmarks" ? "还没有收藏。打开帖子后点“收藏”，就能在这里找到它。" : "这里还没有内容。" }}
        </p>
        <div v-else class="mt-5">
          <RouterLink v-for="item in entries" :key="item.key" :to="item.to" class="ys-ledger-row">
            <div class="flex items-baseline justify-between gap-4">
              <h2 class="ys-ledger-title text-[1.0625rem] font-semibold transition-colors">{{ item.title }}</h2>
              <span class="ys-tabular shrink-0 text-[0.8125rem] text-[var(--ys-ink-muted)]">
                {{ formatRelativeDate(item.created_at) }}
              </span>
            </div>
            <p v-if="item.excerpt" class="mt-1 line-clamp-2 text-[var(--ys-ink-muted)]">{{ item.excerpt }}</p>
          </RouterLink>
          <div v-if="more" class="mt-6 text-center">
            <button type="button" class="ys-pill-outline" :disabled="loadingMore" @click="loadMore">
              {{ loadingMore ? "加载中..." : "加载更多" }}
            </button>
          </div>
        </div>
      </template>
    </template>
  </div>
</template>
