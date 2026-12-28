<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { useRouter } from "vue-router";
import LoadError from "../components/LoadError.vue";
import { DISCOURSE_URL } from "../config/discourse";
import { announce, appState, openAuthDialog } from "../composables/useAppState";
import { describeNotification, refreshUnread } from "../composables/useNotifications";
import { discourseApi, formatRelativeDate, type DiscourseNotification } from "../services/discourse";

const router = useRouter();
const items = ref<DiscourseNotification[]>([]);
const loading = ref(true);
const error = ref("");

const rows = computed(() => items.value.map((n) => ({ n, ...describeNotification(n) })));
const hasUnread = computed(() => items.value.some((n) => !n.read));

async function load() {
  if (!appState.currentUser) {
    items.value = [];
    loading.value = !appState.initialized;
    return;
  }
  loading.value = true;
  error.value = "";
  try {
    items.value = await discourseApi.notifications();
    refreshUnread();
  } catch (e) {
    error.value = e instanceof Error ? e.message : "加载通知失败";
  } finally {
    loading.value = false;
  }
}

async function openItem(n: DiscourseNotification, to: string | null) {
  if (!n.read) {
    n.read = true;
    discourseApi.markNotificationsRead(n.id).then(refreshUnread, () => (n.read = false));
  }
  if (to) router.push(to);
}

async function markAllRead() {
  try {
    await discourseApi.markNotificationsRead();
    items.value.forEach((n) => (n.read = true));
    refreshUnread();
  } catch (e) {
    announce(e instanceof Error ? e.message : "操作失败，请重试", "error");
  }
}

watch([() => appState.initialized, () => appState.currentUser?.id], load);
onMounted(load);
</script>

<template>
  <div class="mx-auto max-w-[50rem] px-5 py-8 sm:px-8 sm:py-12">
    <header class="flex items-end justify-between gap-4 border-b border-[var(--ys-border)] pb-6">
      <h1 class="text-[1.75rem] font-bold tracking-[-0.03em] sm:text-[2.125rem]">通知</h1>
      <button v-if="hasUnread" type="button" class="ys-pill-outline" @click="markAllRead">全部标为已读</button>
    </header>

    <div v-if="loading" class="mt-6 space-y-3">
      <div v-for="n in 4" :key="n" class="h-14 animate-pulse rounded-lg bg-[var(--ys-surface-soft)]" />
    </div>
    <div v-else-if="!appState.currentUser" class="py-16 text-center">
      <p class="text-[var(--ys-ink-muted)]">登录后可以查看通知。</p>
      <button type="button" class="ys-pill-pine mt-4" @click="openAuthDialog">登录</button>
    </div>
    <LoadError v-else-if="error" class="mt-6" :message="error" @retry="load" />
    <p v-else-if="!rows.length" class="py-16 text-center text-[var(--ys-ink-muted)]">
      还没有通知。有人回复或提到你时，会显示在这里。
    </p>
    <ul v-else class="m-0 list-none p-0">
      <li v-for="{ n, text, topic, to } in rows" :key="n.id" class="border-b border-[var(--ys-border)]">
        <component
          :is="to ? 'a' : 'button'"
          :href="to ?? undefined"
          :type="to ? undefined : 'button'"
          class="flex w-full items-start gap-3 py-4 text-left text-inherit no-underline hover:text-[var(--ys-emerald)]"
          @click.exact.prevent="openItem(n, to)"
        >
          <span
            class="mt-2 h-2 w-2 shrink-0 rounded-full"
            :class="n.read ? '' : 'bg-[var(--ys-emerald)]'"
            :role="n.read ? undefined : 'img'"
            :aria-label="n.read ? undefined : '未读'"
          />
          <span class="min-w-0 flex-1">
            <span class="block" :class="{ 'font-semibold': !n.read }">{{ text }}</span>
            <span v-if="topic" class="block truncate text-[0.875rem] text-[var(--ys-ink-muted)]">{{ topic }}</span>
          </span>
          <span class="ys-tabular shrink-0 text-[0.8125rem] text-[var(--ys-ink-muted)]">
            {{ formatRelativeDate(n.created_at) }}
          </span>
        </component>
      </li>
    </ul>
    <p v-if="appState.currentUser && rows.length" class="mt-6 text-center text-[0.8125rem]">
      <a :href="`${DISCOURSE_URL}/u/${encodeURIComponent(appState.currentUser.username)}/notifications`" class="text-[var(--ys-emerald)]">
        查看更早的通知
      </a>
    </p>
  </div>
</template>
