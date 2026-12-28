<script setup lang="ts">
import { computed, nextTick, onMounted, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import FlagDialog from "../components/FlagDialog.vue";
import LoadError from "../components/LoadError.vue";
import MarkdownEditor from "../components/MarkdownEditor.vue";
import PostActions from "../components/PostActions.vue";
import PostEditor from "../components/PostEditor.vue";
import PostReply from "../components/PostReply.vue";
import TopicSettingsDialog from "../components/TopicSettingsDialog.vue";
import { DISCOURSE_URL } from "../config/discourse";
import { appState, announce, openAuthDialog, refreshBootstrap } from "../composables/useAppState";
import { useDraft } from "../composables/useDraft";
import { useReading } from "../composables/useReading";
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
const replyBody = useDraft(() => `topic:${route.params.id}`);
const replyTarget = ref<DiscoursePost | null>(null);
const replyEditor = ref<InstanceType<typeof MarkdownEditor> | null>(null);
const editingFirstPost = ref(false);
const flagging = ref<DiscoursePost | null>(null);
const settingsDialog = ref<InstanceType<typeof TopicSettingsDialog> | null>(null);
const bookmarking = ref(false);
const articleRef = ref<HTMLElement | null>(null);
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

const canReply = computed(
  () => !appState.currentUser || topic.value?.details?.can_create_post === true
);

const topicBookmark = computed(() =>
  topic.value?.bookmarks?.find((b) => b.bookmarkable_type === "Topic")
);

useReading(articleRef, () => topic.value?.id);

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
  replyTarget.value = null;
  editingFirstPost.value = false;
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
  if (target > 1) await jumpTo(target);
}

async function jumpTo(target: number) {
  if (!topic.value) return;
  if (target === 1) {
    window.scrollTo({ top: 0 });
    return;
  }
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
    const updated = likeState(post).acted
      ? await discourseApi.unlikePost(post.id)
      : await discourseApi.likePost(post.id);
    post.actions_summary = updated.actions_summary;
  } catch (e) {
    announce(e instanceof Error ? e.message : "操作失败，请重试", "error");
  }
}

function likeDisabled(post: DiscoursePost) {
  const like = likeState(post);
  return !!appState.currentUser && !like.canAct && !like.canUndo;
}

async function startReply(post: DiscoursePost) {
  if (!appState.currentUser) {
    openAuthDialog();
    return;
  }
  replyTarget.value = post.post_number === 1 ? null : post;
  await nextTick();
  document.getElementById("ys-reply-form")?.scrollIntoView({ block: "center" });
  replyEditor.value?.focus();
}

/** Discourse returns only part of the fields after an edit or a flag, so keep the others. */
function applyUpdate(post: DiscoursePost, updated: DiscoursePost) {
  Object.assign(post, updated);
}

function onFirstPostSaved(updated: DiscoursePost, title?: string) {
  if (!topic.value || !firstPost.value) return;
  applyUpdate(firstPost.value, updated);
  if (title) {
    topic.value.title = title;
    document.title = `${title} | YamikerSuper`;
  }
  editingFirstPost.value = false;
}

function onFlagged(updated: DiscoursePost) {
  const post = topic.value?.post_stream.posts.find((p) => p.id === updated.id);
  if (post) applyUpdate(post, updated);
}

async function removeReply(post: DiscoursePost) {
  if (!topic.value) return;
  const stream = topic.value.post_stream;
  try {
    await discourseApi.deletePost(post.id);
    announce("回复已删除");
    // Discourse keeps a placeholder for a while when authors delete their own reply.
    const [left] = await discourseApi.topicPosts(topic.value.id, [post.id]).catch(() => []);
    if (left && !left.deleted_at) {
      applyUpdate(post, left);
      return;
    }
    stream.posts = stream.posts.filter((p) => p.id !== post.id);
    stream.stream = stream.stream.filter((id) => id !== post.id);
    if (replyTarget.value?.id === post.id) replyTarget.value = null;
  } catch (e) {
    announce(e instanceof Error ? e.message : "删除失败，请重试", "error");
  }
}

async function removeTopic() {
  if (!topic.value) return;
  try {
    await discourseApi.deleteTopic(topic.value.id);
    // For members, Discourse clears the text now and removes the topic from lists a day later.
    announce(
      appState.currentUser?.admin ? "主题已删除" : "内容已删除，标题会在大约一天后从列表移除"
    );
    refreshBootstrap().catch(() => {});
    router.push("/community");
  } catch (e) {
    announce(e instanceof Error ? e.message : "删除失败，请重试", "error");
  }
}

async function toggleBookmark() {
  if (!appState.currentUser) {
    openAuthDialog();
    return;
  }
  const current = topic.value;
  if (!current) return;
  bookmarking.value = true;
  try {
    const existing = topicBookmark.value;
    const others = (current.bookmarks ?? []).filter((b) => b !== existing);
    if (existing) {
      await discourseApi.removeBookmark(existing.id);
      current.bookmarks = others;
      announce("已取消收藏");
    } else {
      const id = await discourseApi.bookmarkTopic(current.id);
      current.bookmarks = [...others, { id, bookmarkable_id: current.id, bookmarkable_type: "Topic" }];
      announce("已收藏，可以在个人主页找到");
    }
  } catch (e) {
    announce(e instanceof Error ? e.message : "操作失败，请重试", "error");
  } finally {
    bookmarking.value = false;
  }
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
      reply_to_post_number: replyTarget.value?.post_number,
    });
    replyBody.value = "";
    replyTarget.value = null;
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

/** Opens links to topics and members inside this app and other Discourse pages on the Discourse site. */
function onContentClick(e: MouseEvent) {
  if (e.defaultPrevented || e.button !== 0 || e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return;
  const link = (e.target as Element).closest?.("a[href]") as HTMLAnchorElement | null;
  if (!link || link.getAttribute("href")!.startsWith("#")) return;
  const url = new URL(link.href);
  const discourse = new URL(DISCOURSE_URL || location.origin);
  if (url.origin !== location.origin && url.origin !== discourse.origin) return;

  const member = url.pathname.match(/^\/u\/([^/]+)\/?$/);
  if (member) {
    e.preventDefault();
    router.push(`/members/${member[1]}`);
  } else if (router.resolve(url.pathname).name === "topic") {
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

    <article v-else-if="topic && firstPost" ref="articleRef" @click="onContentClick">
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

        <div class="mt-5 flex flex-wrap items-center justify-between gap-4">
          <RouterLink
            :to="`/members/${encodeURIComponent(firstPost.username)}`"
            class="flex items-center gap-3 text-inherit no-underline"
          >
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
          </RouterLink>

          <div class="flex flex-wrap gap-2">
            <button
              v-if="appState.currentUser?.admin"
              type="button"
              class="ys-pill-outline"
              @click="settingsDialog?.show(topic.id)"
            >
              内容设置
            </button>
            <button
              type="button"
              class="ys-pill-outline"
              :aria-pressed="!!topicBookmark"
              :disabled="bookmarking"
              @click="toggleBookmark"
            >
              {{ topicBookmark ? "已收藏" : "收藏" }}
            </button>
            <button
              type="button"
              class="ys-pill-outline"
              :aria-pressed="likeState(firstPost).acted"
              :disabled="likeDisabled(firstPost)"
              @click="handleLike(firstPost)"
            >
              {{ likeState(firstPost).acted ? "已赞同" : "赞同" }} · {{ likeState(firstPost).count }}
            </button>
          </div>
        </div>
      </header>

      <!-- Rendered Discourse Cooked HTML -->
      <PostEditor
        v-if="editingFirstPost"
        class="py-6"
        :post="firstPost"
        :title="topic.title"
        @saved="onFirstPostSaved"
        @cancel="editingFirstPost = false"
      />
      <div v-else class="pb-5" data-post-number="1">
        <div class="ys-prose py-8" v-html="firstPost.cooked" />
        <PostActions
          :post="firstPost"
          :can-reply="canReply"
          :deletable="!!topic.details?.can_delete"
          @reply="startReply(firstPost)"
          @edit="editingFirstPost = true"
          @remove="removeTopic"
          @flag="flagging = firstPost"
        />
      </div>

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
            :can-reply="canReply"
            @like="handleLike(post)"
            @reply="startReply(post)"
            @remove="removeReply(post)"
            @flag="flagging = post"
            @updated="applyUpdate(post, $event)"
            @jump="jumpTo"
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
            :can-reply="canReply"
            @like="handleLike(post)"
            @reply="startReply(post)"
            @remove="removeReply(post)"
            @flag="flagging = post"
            @updated="applyUpdate(post, $event)"
            @jump="jumpTo"
          />
        </div>

        <p v-else class="mt-3 text-[0.9375rem] text-[var(--ys-ink-muted)]">
          还没有回复，欢迎分享你的思考或补充实战经验。
        </p>

        <!-- Real Reply Form writing to Discourse -->
        <p v-if="!canReply" class="mt-8 text-[var(--ys-ink-muted)]">
          {{ topic.closed || topic.archived ? "这个主题已关闭，不能再回复。" : "你暂时不能回复这个主题。" }}
        </p>
        <form v-else id="ys-reply-form" class="mt-8 space-y-3" @submit.prevent="handleReply">
          <label for="ys-reply-input" class="block text-[0.875rem] font-semibold text-[var(--ys-ink)]">
            {{ replyTarget ? `回复 ${replyTarget.name || replyTarget.username} #${replyTarget.post_number}` : "参与讨论" }}
            <button
              v-if="replyTarget"
              type="button"
              class="ys-text-button font-normal"
              @click="replyTarget = null"
            >
              改为回复主题
            </button>
          </label>
          <MarkdownEditor
            id="ys-reply-input"
            ref="replyEditor"
            v-model="replyBody"
            :rows="4"
            placeholder="写下你的观点、补充案例或问题..."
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

    <FlagDialog v-model="flagging" @flagged="onFlagged" />
    <TopicSettingsDialog v-if="appState.currentUser?.admin" ref="settingsDialog" />
  </div>
</template>
