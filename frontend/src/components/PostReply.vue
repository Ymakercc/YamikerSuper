<script setup lang="ts">
import { ref } from "vue";
import PostActions from "./PostActions.vue";
import PostEditor from "./PostEditor.vue";
import { formatRelativeDate, likeState, resolveAvatar, type DiscoursePost } from "../services/discourse";

defineProps<{ post: DiscoursePost; likeDisabled: boolean; canReply: boolean }>();
const emit = defineEmits<{
  like: [];
  reply: [];
  remove: [];
  flag: [];
  updated: [post: DiscoursePost];
  jump: [postNumber: number];
}>();

const editing = ref(false);

function onSaved(post: DiscoursePost) {
  editing.value = false;
  emit("updated", post);
}
</script>

<template>
  <div
    :id="`post-${post.post_number}`"
    :data-post-number="post.post_number"
    class="scroll-mt-24 border-b border-[var(--ys-border)] py-5"
  >
    <div class="mb-2 flex items-center justify-between gap-3 text-[0.8125rem]">
      <div class="flex min-w-0 flex-wrap items-center gap-x-2 gap-y-1">
        <RouterLink :to="`/members/${encodeURIComponent(post.username)}`" class="ys-author">
          <img
            v-if="post.avatar_template"
            :src="resolveAvatar(post.avatar_template, 48)"
            alt=""
            class="h-6 w-6 rounded-full object-cover"
            loading="lazy"
          />
          {{ post.name || post.username }}
        </RouterLink>
        <span class="ys-tabular text-[var(--ys-ink-muted)]">
          #{{ post.post_number }} · {{ formatRelativeDate(post.created_at) }}
        </span>
        <button
          v-if="post.reply_to_user && post.reply_to_post_number"
          type="button"
          class="text-[var(--ys-ink-muted)] hover:text-[var(--ys-emerald)]"
          @click="emit('jump', post.reply_to_post_number)"
        >
          回复 {{ post.reply_to_user.name || post.reply_to_user.username }} #{{ post.reply_to_post_number }}
        </button>
      </div>
      <button
        type="button"
        class="ys-tabular shrink-0 text-[var(--ys-ink-muted)] enabled:hover:text-[var(--ys-emerald)]"
        :aria-pressed="likeState(post).acted"
        :disabled="likeDisabled"
        @click="emit('like')"
      >
        {{ likeState(post).acted ? "已赞同" : "赞同" }} · {{ likeState(post).count }}
      </button>
    </div>
    <PostEditor v-if="editing" :post="post" @saved="onSaved" @cancel="editing = false" />
    <template v-else>
      <div class="ys-prose text-[0.9375rem]" v-html="post.cooked" />
      <PostActions
        class="mt-2"
        :post="post"
        :can-reply="canReply"
        :deletable="!!post.can_delete"
        @reply="emit('reply')"
        @edit="editing = true"
        @remove="emit('remove')"
        @flag="emit('flag')"
      />
    </template>
  </div>
</template>
