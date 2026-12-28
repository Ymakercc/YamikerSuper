<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { useRouter } from "vue-router";
import { appState, announce, refreshBootstrap } from "../composables/useAppState";
import { useDraft } from "../composables/useDraft";
import MarkdownEditor from "./MarkdownEditor.vue";
import { useNativeDialog } from "../composables/useDialog";
import { discourseApi } from "../services/discourse";

const router = useRouter();
const dialogRef = ref<HTMLDialogElement | null>(null);
const { open, close, onClose, onPointerDown, onPointerUp } =
  useNativeDialog(dialogRef);

const title = useDraft(() => "new-title");
const body = useDraft(() => "new-body");
const categoryId = ref<number>(0);
const submitting = ref(false);
const errorMsg = ref("");

const postableSpaces = computed(() =>
  appState.spaces.filter((s) => s.can_create_topic)
);

watch(
  () => appState.composerModalTick,
  () => {
    errorMsg.value = "";
    categoryId.value =
      (postableSpaces.value.find((s) => s.id === appState.composerDefaultCategoryId) ??
        postableSpaces.value[0])?.id ?? 0;
    open();
  }
);

async function handlePublish() {
  if (!title.value.trim() || !body.value.trim()) {
    errorMsg.value = "请填写标题和正文内容";
    return;
  }
  submitting.value = true;
  errorMsg.value = "";
  try {
    const res = await discourseApi.createTopic({
      title: title.value.trim(),
      raw: body.value.trim(),
      category: categoryId.value,
    });
    title.value = "";
    body.value = "";
    refreshBootstrap().catch(() => {});
    close();
    if (res.status === "pending") {
      announce("主题已提交，审核通过后会显示");
    } else {
      announce("主题发布成功");
      router.push(`/t/${res.post.topic_id}`);
    }
  } catch (e) {
    errorMsg.value = e instanceof Error ? e.message : "发布失败，请稍后重试";
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <dialog
    ref="dialogRef"
    class="ys-dialog"
    closedby="any"
    aria-labelledby="ys-composer-title"
    @close="onClose"
    @pointerdown="onPointerDown"
    @pointerup="onPointerUp"
  >
    <header class="flex items-start justify-between gap-4 border-b border-[var(--ys-border)] px-6 py-5">
      <div>
        <h1 id="ys-composer-title" class="text-[1.25rem] font-bold text-[var(--ys-ink)]">
          发布新经验 / 讨论
        </h1>
        <p class="mt-1 text-[0.8125rem] text-[var(--ys-ink-muted)]">
          草稿会保存在这台设备上，直到你发布或退出登录。
        </p>
      </div>
      <button
        type="button"
        class="inline-flex min-h-9 min-w-9 items-center justify-center rounded-full border border-[var(--ys-border)] text-[var(--ys-ink-muted)] hover:text-[var(--ys-ink)]"
        aria-label="关闭发帖弹窗"
        @click="close"
      >
        ✕
      </button>
    </header>

    <form class="space-y-4 overflow-y-auto px-6 py-5" @submit.prevent="handlePublish">
      <div class="space-y-1.5">
        <label for="ys-post-space" class="block text-[0.8125rem] font-semibold text-[var(--ys-ink)]">
          发布到空间
        </label>
        <select
          id="ys-post-space"
          v-model.number="categoryId"
          class="w-full min-h-10 rounded-lg border border-[var(--ys-border)] bg-[var(--ys-canvas)] px-3.5 py-2 text-[0.9375rem] text-[var(--ys-ink)]"
        >
          <option v-for="sp in postableSpaces" :key="sp.id" :value="sp.id">
            {{ sp.group }} / {{ sp.name }}
          </option>
        </select>
      </div>

      <div class="space-y-1.5">
        <label for="ys-post-title" class="block text-[0.8125rem] font-semibold text-[var(--ys-ink)]">
          标题
        </label>
        <input
          id="ys-post-title"
          v-model="title"
          type="text"
          required
          minlength="4"
          autofocus
          placeholder="例如：我是如何用 AI 工作流精读 10 篇英文论文的"
          class="w-full min-h-10 rounded-lg border border-[var(--ys-border)] bg-[var(--ys-canvas)] px-3.5 py-2 text-[0.9375rem] text-[var(--ys-ink)]"
        />
      </div>

      <div class="space-y-1.5">
        <label for="ys-post-body" class="block text-[0.8125rem] font-semibold text-[var(--ys-ink)]">
          正文
        </label>
        <MarkdownEditor
          id="ys-post-body"
          v-model="body"
          :rows="8"
          placeholder="写下你的思考框架、实操步骤或遇到的问题..."
        />
      </div>

      <p v-if="!postableSpaces.length" class="text-[0.875rem] text-[var(--ys-ink-muted)]">
        你还没有可以发帖的空间。
      </p>
      <p
        v-if="errorMsg"
        role="alert"
        class="rounded-lg border border-red-400/40 bg-red-500/10 px-3.5 py-2 text-[0.8125rem] text-red-700 dark:text-red-300"
      >
        {{ errorMsg }}
      </p>

      <div class="flex items-center justify-end gap-2 pt-1">
        <button type="button" class="ys-pill-outline" @click="close">取消</button>
        <button type="submit" class="ys-pill-pine" :disabled="submitting || !categoryId">
          {{ submitting ? "发布中..." : "发布主题" }}
        </button>
      </div>
    </form>

    <div class="border-t border-[var(--ys-border)] bg-[var(--ys-surface-soft)] px-6 py-3 text-[0.8125rem] text-[var(--ys-ink-muted)]">
      清晰的背景与步骤描述，更容易获得高质量回复。
    </div>
  </dialog>
</template>
