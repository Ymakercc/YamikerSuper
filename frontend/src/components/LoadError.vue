<script setup lang="ts">
defineProps<{ message: string }>();
defineEmits<{ retry: [] }>();
</script>

<template>
  <div
    role="alert"
    class="rounded-2xl border border-[var(--ys-border)] bg-[var(--ys-surface)] p-8 text-center text-[0.9375rem] text-[var(--ys-ink-muted)]"
  >
    <p>{{ message }}</p>
    <button type="button" class="ys-pill-outline mt-4" @click="$emit('retry')">重试</button>
  </div>
</template>
