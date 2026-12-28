<script setup lang="ts">
import { nextTick, ref, useTemplateRef } from "vue";
import { appState, announce, openAuthDialog } from "../composables/useAppState";
import { discourseApi } from "../services/discourse";

defineProps<{ id: string; rows: number; placeholder?: string }>();
const text = defineModel<string>({ required: true });

const input = useTemplateRef<HTMLTextAreaElement>("input");
const picker = useTemplateRef<HTMLInputElement>("picker");
const uploads = ref(0);
const previewHtml = ref<string | null>(null);
const previewLoading = ref(false);

defineExpose({ focus: () => input.value?.focus() });

async function togglePreview() {
  if (previewHtml.value !== null) {
    previewHtml.value = null;
    return;
  }
  if (!requireLogin()) return;
  previewLoading.value = true;
  try {
    previewHtml.value = text.value.trim() ? await discourseApi.preview(text.value) : "";
  } catch (e) {
    announce(e instanceof Error ? e.message : "预览失败", "error");
  } finally {
    previewLoading.value = false;
  }
}

function requireLogin() {
  if (appState.currentUser) return true;
  openAuthDialog();
  return false;
}

function pickImages() {
  if (requireLogin()) picker.value?.click();
}

function onPicked(e: Event) {
  const field = e.target as HTMLInputElement;
  uploadAll(field.files);
  field.value = "";
}

function onPaste(e: ClipboardEvent) {
  // Copying from Word or Excel puts a picture of the text on the clipboard as well.
  if (e.clipboardData?.types.includes("text/plain")) return;
  uploadAll(e.clipboardData?.files, e);
}

function uploadAll(files: FileList | null | undefined, e?: Event) {
  const images = Array.from(files ?? []).filter((f) => f.type.startsWith("image/"));
  if (!images.length) return;
  e?.preventDefault();
  if (requireLogin()) images.forEach(upload);
}

async function upload(file: File) {
  uploads.value += 1;
  // The marker keeps the place in the text while the user goes on typing.
  const marker = `![正在上传 ${file.name.replace(/[[\]|]/g, "")} #${Math.random().toString(36).slice(2, 7)}]()`;
  await insert(marker);
  let result = "";
  try {
    const image = await discourseApi.uploadImage(file);
    const name = image.original_filename.replace(/\.[^.]+$/, "").replace(/[[\]|]/g, " ").trim();
    const size = image.width && image.height ? `|${image.width}x${image.height}` : "";
    result = `![${name || "图片"}${size}](${image.short_url})`;
  } catch (e) {
    announce(e instanceof Error ? e.message : "图片上传失败", "error");
  }
  text.value = text.value.replace(marker, () => result);
  uploads.value -= 1;
}

async function insert(snippet: string) {
  const el = input.value;
  const start = el?.selectionStart ?? text.value.length;
  const end = el?.selectionEnd ?? start;
  const before = text.value.slice(0, start);
  const lead = before && !before.endsWith("\n") ? "\n" : "";
  text.value = `${before}${lead}${snippet}\n${text.value.slice(end)}`;
  const caret = start + lead.length + snippet.length + 1;
  await nextTick();
  el?.setSelectionRange(caret, caret);
}

const uploading = () => uploads.value > 0;
</script>

<template>
  <div class="overflow-hidden rounded-xl border border-[var(--ys-border)] bg-[var(--ys-surface)] focus-within:border-[var(--ys-emerald)]">
    <div
      v-if="previewHtml !== null"
      class="ys-prose min-h-[7rem] max-w-none overflow-y-auto px-4 py-3"
      style="max-height: 24rem"
      aria-label="预览"
      v-html="previewHtml || '<p>还没有内容</p>'"
    />
    <textarea
      v-show="previewHtml === null"
      :id="id"
      ref="input"
      v-model="text"
      :rows="rows"
      :placeholder="placeholder"
      class="block w-full resize-y bg-transparent px-4 py-3 text-[0.9375rem] leading-relaxed text-[var(--ys-ink)]"
      style="outline: none"
      @paste="onPaste"
      @dragover.prevent
      @drop="uploadAll($event.dataTransfer?.files, $event)"
    />
    <div class="flex items-center gap-1 border-t border-[var(--ys-border)] px-2 py-1 text-[0.8125rem]">
      <button type="button" class="ys-text-button" :disabled="previewHtml !== null" @click="pickImages">
        添加图片
      </button>
      <button type="button" class="ys-text-button" :disabled="previewLoading || uploading()" @click="togglePreview">
        {{ previewHtml !== null ? "继续编辑" : previewLoading ? "加载中..." : "预览" }}
      </button>
      <span class="ml-auto px-2 text-[var(--ys-ink-muted)]" role="status">
        {{ uploading() ? "图片上传中..." : "支持 Markdown" }}
      </span>
      <input ref="picker" type="file" accept="image/*" multiple hidden @change="onPicked" />
    </div>
  </div>
</template>
