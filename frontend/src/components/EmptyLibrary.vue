<script setup lang="ts">
import { appState } from "../composables/useAppState";

defineProps<{ setting: string }>();
</script>

<template>
  <div class="rounded-2xl border border-dashed border-[var(--ys-border-strong)] p-10 text-center text-[var(--ys-ink-muted)]">
    <p>这里还没有内容。</p>
    <p v-if="appState.currentUser?.admin" class="mt-2">
      打开任意一篇帖子，点“内容设置”，勾选“{{ setting }}”，它就会出现在这里。
    </p>
  </div>
</template>
