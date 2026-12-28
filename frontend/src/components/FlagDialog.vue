<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { announce } from "../composables/useAppState";
import { useNativeDialog } from "../composables/useDialog";
import { discourseApi, flagReasons, type DiscoursePost } from "../services/discourse";

const post = defineModel<DiscoursePost | null>({ required: true });
const emit = defineEmits<{ flagged: [post: DiscoursePost] }>();

const dialogRef = ref<HTMLDialogElement | null>(null);
const { open, close, onClose, onPointerDown, onPointerUp } = useNativeDialog(dialogRef);

const reasonId = ref(0);
const message = ref("");
const submitting = ref(false);
const errorMsg = ref("");

const reasons = computed(() => (post.value ? flagReasons(post.value) : []));
const reason = computed(() => reasons.value.find((r) => r.id === reasonId.value));

watch(post, (value) => {
  if (!value) return;
  reasonId.value = reasons.value[0]?.id ?? 0;
  message.value = "";
  errorMsg.value = "";
  open();
});

function handleClose() {
  onClose();
  post.value = null;
}

async function submit() {
  if (!post.value || !reason.value) return;
  submitting.value = true;
  errorMsg.value = "";
  try {
    const text = reason.value.needsMessage ? message.value.trim() : undefined;
    emit("flagged", await discourseApi.flagPost(post.value.id, reason.value.id, text));
    announce("举报已提交，管理员会尽快处理");
    close();
  } catch (e) {
    errorMsg.value = e instanceof Error ? e.message : "举报失败，请稍后重试";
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
    aria-labelledby="ys-flag-title"
    @close="handleClose"
    @pointerdown="onPointerDown"
    @pointerup="onPointerUp"
  >
    <header class="border-b border-[var(--ys-border)] px-6 py-5">
      <h1 id="ys-flag-title" class="text-[1.25rem] font-bold">举报这条内容</h1>
      <p class="mt-1 text-[0.8125rem] text-[var(--ys-ink-muted)]">只有管理员能看到是谁举报的。</p>
    </header>
    <form class="space-y-4 overflow-y-auto px-6 py-5" @submit.prevent="submit">
      <fieldset class="space-y-2">
        <legend class="ys-sr-only">举报原因</legend>
        <label v-for="r in reasons" :key="r.id" class="flex cursor-pointer items-start gap-3 rounded-lg px-2 py-1.5 hover:bg-[var(--ys-surface-soft)]">
          <input v-model="reasonId" type="radio" name="ys-flag-reason" :value="r.id" class="mt-1.5" />
          <span>
            <span class="block font-semibold">{{ r.label }}</span>
            <span class="block text-[0.8125rem] text-[var(--ys-ink-muted)]">{{ r.hint }}</span>
          </span>
        </label>
      </fieldset>
      <label v-if="reason?.needsMessage" class="block space-y-1.5">
        <span class="ys-label">补充说明</span>
        <textarea v-model="message" rows="3" required minlength="10" maxlength="500" class="ys-field" />
      </label>
      <p v-if="errorMsg" role="alert" class="ys-form-error">{{ errorMsg }}</p>
      <div class="flex justify-end gap-2">
        <button type="button" class="ys-pill-outline" @click="close">取消</button>
        <button type="submit" class="ys-pill-pine" :disabled="submitting || !reason">
          {{ submitting ? "提交中..." : "提交举报" }}
        </button>
      </div>
    </form>
  </dialog>
</template>
