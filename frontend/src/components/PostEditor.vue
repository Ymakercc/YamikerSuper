<script setup lang="ts">
import { onMounted, ref } from "vue";
import LoadError from "./LoadError.vue";
import MarkdownEditor from "./MarkdownEditor.vue";
import { discourseApi, type DiscoursePost } from "../services/discourse";

/** `title` is only passed for the first post of a topic, whose title can be edited too. */
const props = defineProps<{ post: DiscoursePost; title?: string }>();
const emit = defineEmits<{ saved: [post: DiscoursePost, title?: string]; cancel: [] }>();

const original = ref<string | null>(null);
const raw = ref("");
const newTitle = ref(props.title ?? "");
const saving = ref(false);
const loadError = ref("");
const errorMsg = ref("");

async function load() {
  loadError.value = "";
  try {
    const post = await discourseApi.post(props.post.id);
    original.value = raw.value = post.raw ?? "";
  } catch (e) {
    loadError.value = e instanceof Error ? e.message : "加载原文失败";
  }
}

async function save() {
  if (original.value === null || !raw.value.trim()) return;
  saving.value = true;
  errorMsg.value = "";
  try {
    const title = props.title === undefined ? undefined : newTitle.value.trim();
    const post = await discourseApi.updatePost(props.post.id, raw.value.trim(), original.value, title);
    emit("saved", post, title);
  } catch (e) {
    errorMsg.value = e instanceof Error ? e.message : "保存失败，请稍后重试";
  } finally {
    saving.value = false;
  }
}

onMounted(load);
</script>

<template>
  <LoadError v-if="loadError" :message="loadError" @retry="load" />
  <div v-else-if="original === null" class="h-32 animate-pulse rounded-xl bg-[var(--ys-surface-soft)]" />
  <form v-else class="space-y-3 py-4" @submit.prevent="save">
    <label v-if="title !== undefined" class="block space-y-1.5">
      <span class="ys-label">标题</span>
      <input v-model="newTitle" type="text" required minlength="4" class="ys-field" />
    </label>
    <label :for="`ys-edit-${post.id}`" class="ys-label">正文</label>
    <MarkdownEditor :id="`ys-edit-${post.id}`" v-model="raw" :rows="title === undefined ? 5 : 14" />
    <p v-if="errorMsg" role="alert" class="ys-form-error">{{ errorMsg }}</p>
    <div class="flex justify-end gap-2">
      <button type="button" class="ys-pill-outline" @click="emit('cancel')">取消</button>
      <button type="submit" class="ys-pill-pine" :disabled="saving">{{ saving ? "保存中..." : "保存修改" }}</button>
    </div>
  </form>
</template>
