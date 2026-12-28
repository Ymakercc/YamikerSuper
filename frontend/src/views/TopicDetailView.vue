<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { useRoute } from "vue-router";
import { appState, announce, openAuthDialog } from "../composables/useAppState";
import {
  discourseApi,
  formatRelativeDate,
  resolveAvatar,
  type DiscoursePost,
  type TopicDetailResponse,
} from "../services/discourse";

const route = useRoute();
const topic = ref<TopicDetailResponse | null>(null);
const loading = ref(true);
const error = ref("");
const replyBody = ref("");
const replying = ref(false);
const likedIds = ref<Set<number>>(new Set());

const firstPost = computed<DiscoursePost | null>(
  () => topic.value?.post_stream?.posts?.[0] || null
);

const replies = computed<DiscoursePost[]>(
  () => topic.value?.post_stream?.posts?.slice(1) || []
);

const spaceName = computed(() => {
  if (!topic.value) return "";
  return (
    appState.spaces.find((s) => s.id === topic.value?.category_id)?.name || "社区讨论"
  );
});

async function loadTopic() {
  loading.value = true;
  error.value = "";
  try {
    const id = String(route.params.id);
    topic.value = await discourseApi.topic(id);
    if (topic.value?.title) {
      document.title = `${topic.value.title} | YamikerSuper`;
    }
  } catch (e) {
    error.value = e instanceof Error ? e.message : "加载帖子失败";
  } finally {
    loading.value = false;
  }
}

async function handleLike(post: DiscoursePost) {
  if (!appState.currentUser) {
    openAuthDialog();
    return;
  }
  if (likedIds.value.has(post.id)) return;
  try {
    await discourseApi.likePost(post.id);
    likedIds.value.add(post.id);
    announce("已赞同该内容");
  } catch (e) {
    announce(e instanceof Error ? e.message : "赞同失败");
  }
}

async function handleReply() {
  if (!appState.currentUser) {
    openAuthDialog();
    return;
  }
  if (!topic.value || !replyBody.value.trim()) return;
  replying.value = true;
  try {
    await discourseApi.createReply({
      topic_id: topic.value.id,
      raw: replyBody.value.trim(),
    });
    replyBody.value = "";
    announce("回复已发布");
    await loadTopic();
  } catch (e) {
    announce(e instanceof Error ? e.message : "回复失败");
  } finally {
    replying.value = false;
  }
}

watch(() => route.params.id, loadTopic);
onMounted(loadTopic);
</script>

<template>
  <div class="mx-auto max-w-[50rem] px-5 py-8 sm:px-8 sm:py-12">
    <nav aria-label="返回导航" class="mb-6">
      <RouterLink
        to="/community"
        class="inline-flex items-center gap-1.5 text-[0.8125rem] font-medium text-[var(--ys-ink-muted)] no-underline hover:text-[var(--ys-emerald)]"
      >
        <span aria-hidden="true">←</span>
        <span>返回讨论广场</span>
      </RouterLink>
    </nav>

    <div v-if="loading" class="space-y-4">
      <div class="h-10 w-3/4 animate-pulse rounded-lg bg-[var(--ys-surface-soft)]" />
      <div class="h-56 animate-pulse rounded-xl bg-[var(--ys-surface-soft)]" />
    </div>

    <p v-else-if="error" role="alert" class="text-[0.9375rem] text-[var(--ys-ink-muted)]">
      {{ error }}
    </p>

    <article v-else-if="topic && firstPost">
      <header class="border-b border-[var(--ys-border)] pb-6">
        <div class="mb-3 flex flex-wrap items-center gap-2 text-[0.8125rem] text-[var(--ys-ink-muted)]">
          <span class="font-semibold text-[var(--ys-emerald)]">{{ spaceName }}</span>
          <span aria-hidden="true">·</span>
          <span class="ys-tabular">{{ formatRelativeDate(topic.created_at) }}</span>
          <span aria-hidden="true">·</span>
          <span class="ys-tabular">{{ topic.views }} 阅读</span>
        </div>

        <h1 class="text-[1.75rem] font-bold leading-tight tracking-[-0.03em] text-[var(--ys-ink)] sm:text-[2.25rem]">
          {{ topic.title }}
        </h1>

        <div class="mt-5 flex items-center justify-between gap-4">
          <div class="flex items-center gap-3">
            <img
              v-if="firstPost.avatar_template"
              :src="resolveAvatar(firstPost.avatar_template, 64)"
              alt=""
              class="h-9 w-9 rounded-full object-cover"
            />
            <div>
              <div class="text-[0.9375rem] font-semibold text-[var(--ys-ink)]">
                {{ firstPost.name || firstPost.username }}
              </div>
              <div class="text-[0.8125rem] text-[var(--ys-ink-muted)]">
                @{{ firstPost.username }}
              </div>
            </div>
          </div>

          <button
            type="button"
            class="ys-pill-outline"
            :disabled="likedIds.has(firstPost.id)"
            @click="handleLike(firstPost)"
          >
            {{ likedIds.has(firstPost.id) ? "已赞同" : `赞同 · ${topic.like_count}` }}
          </button>
        </div>
      </header>

      <!-- Rendered Discourse Cooked HTML -->
      <div class="ys-prose py-8" v-html="firstPost.cooked" />

      <!-- Replies -->
      <section class="border-t border-[var(--ys-border)] pt-8" aria-label="评论讨论">
        <h2 class="ys-tabular text-[1.125rem] font-bold text-[var(--ys-ink)]">
          社区讨论（{{ replies.length }}）
        </h2>

        <div v-if="replies.length" class="mt-4 divide-y divide-[var(--ys-border)]">
          <div v-for="post in replies" :key="post.id" class="py-5">
            <div class="mb-2 flex items-center justify-between gap-3 text-[0.8125rem]">
              <div class="flex items-center gap-2">
                <img
                  v-if="post.avatar_template"
                  :src="resolveAvatar(post.avatar_template, 48)"
                  alt=""
                  class="h-6 w-6 rounded-full object-cover"
                  loading="lazy"
                />
                <span class="font-semibold text-[var(--ys-ink)]">{{ post.name || post.username }}</span>
                <span class="ys-tabular text-[var(--ys-ink-muted)]">{{ formatRelativeDate(post.created_at) }}</span>
              </div>
              <button
                type="button"
                class="text-[var(--ys-ink-muted)] hover:text-[var(--ys-emerald)]"
                @click="handleLike(post)"
              >
                {{ likedIds.has(post.id) ? "已赞同" : "赞同" }}
              </button>
            </div>
            <div class="ys-prose text-[0.9375rem]" v-html="post.cooked" />
          </div>
        </div>

        <p v-else class="mt-3 text-[0.9375rem] text-[var(--ys-ink-muted)]">
          还没有回复，欢迎分享你的思考或补充实战经验。
        </p>

        <!-- Real Reply Form writing to Discourse -->
        <form class="mt-8 space-y-3" @submit.prevent="handleReply">
          <label for="ys-reply-input" class="block text-[0.875rem] font-semibold text-[var(--ys-ink)]">
            参与讨论
          </label>
          <textarea
            id="ys-reply-input"
            v-model="replyBody"
            rows="4"
            placeholder="写下你的观点、补充案例或问题（支持 Markdown）..."
            class="w-full rounded-xl border border-[var(--ys-border)] bg-[var(--ys-surface)] px-4 py-3 text-[0.9375rem] text-[var(--ys-ink)]"
          />
          <div class="flex items-center justify-between gap-3">
            <span class="text-[0.8125rem] text-[var(--ys-ink-muted)]">
              {{ appState.currentUser ? `当前以 ${appState.currentUser.name} 身份发言` : "发言前需登录本地社区账号" }}
            </span>
            <button type="submit" class="ys-pill-pine" :disabled="replying">
              {{ replying ? "发送中..." : appState.currentUser ? "发表回复" : "登录并回复" }}
            </button>
          </div>
        </form>
      </section>
    </article>
  </div>
</template>
