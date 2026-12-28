<script setup lang="ts">
import { computed, nextTick, onMounted, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import LoadError from "../components/LoadError.vue";
import PostReply from "../components/PostReply.vue";
import { DISCOURSE_URL } from "../config/discourse";
import { appState, announce, openAuthDialog } from "../composables/useAppState";
import {
  discourseApi,
  formatRelativeDate,
  likeState,
  resolveAvatar,
  type DiscoursePost,
  type TopicDetailResponse,
} from "../services/discourse";

const route = useRoute();
const router = useRouter();
const topic = ref<TopicDetailResponse | null>(null);
const loading = ref(true);
const error = ref("");
const replyBody = ref("");
const replying = ref(false);
const loadingMore = ref(false);
let requestId = 0;

const firstPost = computed<DiscoursePost | null>(
  () => topic.value?.post_stream.posts[0] ?? null
);

/** Posts that are loaded without a gap, then the user's own new replies beyond that gap. */
const loadedPosts = computed(() => {
  const { posts, stream } = topic.value?.post_stream ?? { posts: [], stream: [] };
  const byId = new Map(posts.map((p) => [p.id, p]));
  const gap = stream.findIndex((id) => !byId.has(id));
  const inOrder = (ids: number[]) => ids.flatMap((id) => byId.get(id) ?? []);
  return gap === -1
    ? { before: inOrder(stream).slice(1), after: [], missing: [] }
    : {
        before: inOrder(stream.slice(0, gap)).slice(1),
        after: inOrder(stream.slice(gap)),
        missing: stream.filter((id) => !byId.has(id)),
      };
});

const replyCount = computed(() => Math.max((topic.value?.post_stream.stream.length ?? 1) - 1, 0));

const spaceName = computed(() => {
  if (!topic.value) return "";
  return (
    appState.spaces.find((s) => s.id === topic.value?.category_id)?.name || "社区讨论"
  );
});

async function loadTopic() {
  const current = ++requestId;
  loading.value = true;
  loadingMore.value = false;
  error.value = "";
  try {
    const res = await discourseApi.topic(Number(route.params.id));
    if (current !== requestId) return;
    topic.value = res;
    document.title = `${res.title} | YamikerSuper`;
  } catch (e) {
    if (current !== requestId) return;
    error.value = e instanceof Error ? e.message : "加载帖子失败";
  } finally {
    if (current === requestId) loading.value = false;
  }
  if (current === requestId && !error.value) await showLinkedReply();
}

async function loadMore() {
  if (!topic.value) return;
  const current = requestId;
  loadingMore.value = true;
  try {
    const ids = loadedPosts.value.missing.slice(0, 20);
    const posts = await discourseApi.topicPosts(topic.value.id, ids);
    if (current !== requestId) return;
    // Drop ids that did not come back (deleted meanwhile), or they would be requested forever.
    const received = new Set(posts.map((p) => p.id));
    const stream = topic.value.post_stream;
    stream.stream = stream.stream.filter((id) => !ids.includes(id) || received.has(id));
    stream.posts.push(...posts);
  } catch (e) {
    if (current === requestId) announce(e instanceof Error ? e.message : "加载更多回复失败", "error");
  } finally {
    if (current === requestId) loadingMore.value = false;
  }
}

/** For links such as /t/slug/12/35: load replies up to number 35 and scroll to it. */
async function showLinkedReply() {
  const target = Number(route.params.post);
  if (!topic.value || !(target > 1)) return;
  const current = requestId;
  for (;;) {
    const { before, missing } = loadedPosts.value;
    const found = before.find((p) => p.post_number >= target);
    if (found) {
      await nextTick();
      document.getElementById(`post-${found.post_number}`)?.scrollIntoView();
      return;
    }
    if (!missing.length) return;
    await loadMore();
    if (current !== requestId || loadedPosts.value.missing.length === missing.length) return;
  }
}

async function handleLike(post: DiscoursePost) {
  if (!appState.currentUser) {
    openAuthDialog();
    return;
  }
  try {
    const updated = await discourseApi.likePost(post.id);
    post.actions_summary = updated.actions_summary;
  } catch (e) {
    announce(e instanceof Error ? e.message : "赞同失败", "error");
  }
}

function likeDisabled(post: DiscoursePost) {
  return !!appState.currentUser && !likeState(post).canAct;
}

async function handleReply() {
  if (!appState.currentUser) {
    openAuthDialog();
    return;
  }
  if (!topic.value || !replyBody.value.trim()) return;
  replying.value = true;
  const current = requestId;
  try {
    const res = await discourseApi.createReply({
      topic_id: topic.value.id,
      raw: replyBody.value.trim(),
    });
    replyBody.value = "";
    if (res.status === "pending") {
      announce("回复已提交，审核通过后会显示");
      return;
    }
    announce("回复已发布");
    if (current === requestId) {
      topic.value.post_stream.posts.push(res.post);
      topic.value.post_stream.stream.push(res.post.id);
    }
  } catch (e) {
    announce(e instanceof Error ? e.message : "回复失败", "error");
  } finally {
    replying.value = false;
  }
}

/** Opens links to other topics inside this app and other Discourse pages on the Discourse site. */
function onContentClick(e: MouseEvent) {
  if (e.defaultPrevented || e.button !== 0 || e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return;
  const link = (e.target as Element).closest?.("a[href]") as HTMLAnchorElement | null;
  if (!link || link.getAttribute("href")!.startsWith("#")) return;
  const url = new URL(link.href);
  const discourse = new URL(DISCOURSE_URL || location.origin);
  if (url.origin !== location.origin && url.origin !== discourse.origin) return;

  if (router.resolve(url.pathname).name === "topic") {
    e.preventDefault();
    router.push(url.pathname);
  } else if (DISCOURSE_URL && /^\/(u|g|c|tag|tags|badges)\//.test(url.pathname)) {
    e.preventDefault();
    location.assign(DISCOURSE_URL + url.pathname + url.search + url.hash);
  }
}

watch(() => [route.params.id, route.params.post], loadTopic);
watch(() => appState.sessionTick, loadTopic);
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

    <LoadError v-else-if="error" :message="error" @retry="loadTopic" />

    <article v-else-if="topic && firstPost" @click="onContentClick">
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
            :disabled="likeDisabled(firstPost)"
            @click="handleLike(firstPost)"
          >
            {{ likeState(firstPost).acted ? "已赞同" : "赞同" }} · {{ likeState(firstPost).count }}
          </button>
        </div>
      </header>

      <!-- Rendered Discourse Cooked HTML -->
      <div class="ys-prose py-8" v-html="firstPost.cooked" />

      <!-- Replies -->
      <section class="border-t border-[var(--ys-border)] pt-8" aria-label="评论讨论">
        <h2 class="ys-tabular text-[1.125rem] font-bold text-[var(--ys-ink)]">
          社区讨论（{{ replyCount }}）
        </h2>

        <div v-if="replyCount" class="mt-4">
          <PostReply
            v-for="post in loadedPosts.before"
            :key="post.id"
            :post="post"
            :like-disabled="likeDisabled(post)"
            @like="handleLike(post)"
          />
          <div v-if="loadedPosts.missing.length" class="border-b border-[var(--ys-border)] py-5 text-center">
            <button type="button" class="ys-pill-outline" :disabled="loadingMore" @click="loadMore">
              {{ loadingMore ? "加载中..." : `加载更多回复（还有 ${loadedPosts.missing.length} 条）` }}
            </button>
          </div>
          <PostReply
            v-for="post in loadedPosts.after"
            :key="post.id"
            :post="post"
            :like-disabled="likeDisabled(post)"
            @like="handleLike(post)"
          />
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
              {{ appState.currentUser ? `当前以 ${appState.currentUser.name} 身份发言` : "发言前需要登录" }}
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
