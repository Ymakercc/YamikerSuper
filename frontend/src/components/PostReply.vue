<script setup lang="ts">
import { formatRelativeDate, likeState, resolveAvatar, type DiscoursePost } from "../services/discourse";

defineProps<{ post: DiscoursePost; likeDisabled: boolean }>();
defineEmits<{ like: [] }>();
</script>

<template>
  <div :id="`post-${post.post_number}`" class="scroll-mt-24 border-b border-[var(--ys-border)] py-5">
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
        class="ys-tabular text-[var(--ys-ink-muted)] enabled:hover:text-[var(--ys-emerald)]"
        :disabled="likeDisabled"
        @click="$emit('like')"
      >
        {{ likeState(post).acted ? "已赞同" : "赞同" }} · {{ likeState(post).count }}
      </button>
    </div>
    <div class="ys-prose text-[0.9375rem]" v-html="post.cooked" />
  </div>
</template>
