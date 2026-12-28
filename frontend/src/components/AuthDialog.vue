<script setup lang="ts">
import { ref, watch } from "vue";
import {
  appState,
  announce,
  refreshBootstrap,
} from "../composables/useAppState";
import { useNativeDialog } from "../composables/useDialog";
import { discourseApi } from "../services/discourse";
import { DISCOURSE_URL } from "../config/discourse";

const dialogRef = ref<HTMLDialogElement | null>(null);
const { open, close, onClose, onPointerDown, onPointerUp } =
  useNativeDialog(dialogRef);

const loginInput = ref("");
const passwordInput = ref("");
const submitting = ref(false);
const errorMsg = ref("");

watch(
  () => appState.authModalTick,
  () => {
    errorMsg.value = "";
    open();
  }
);

function handleClose() {
  passwordInput.value = "";
  onClose();
}

async function submitLogin() {
  submitting.value = true;
  errorMsg.value = "";
  try {
    const res = await discourseApi.login(loginInput.value.trim(), passwordInput.value);
    if (res.error) {
      errorMsg.value = res.error;
      return;
    }
    await refreshBootstrap();
    appState.sessionTick += 1;
    announce(`欢迎回来，${appState.currentUser?.name || loginInput.value}`);
    close();
  } catch (e) {
    errorMsg.value = e instanceof Error ? e.message : "登录失败，请检查账号和密码";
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
    aria-labelledby="ys-auth-title"
    @close="handleClose"
    @pointerdown="onPointerDown"
    @pointerup="onPointerUp"
  >
    <header class="flex items-start justify-between gap-4 border-b border-[var(--ys-border)] px-6 py-5">
      <div>
        <h1 id="ys-auth-title" class="text-[1.25rem] font-bold text-[var(--ys-ink)]">
          登录 YamikerSuper
        </h1>
        <p class="mt-1 text-[0.8125rem] text-[var(--ys-ink-muted)]">
          登录后即可发帖、回复和点赞。
        </p>
      </div>
      <button
        type="button"
        class="inline-flex min-h-9 min-w-9 items-center justify-center rounded-full border border-[var(--ys-border)] text-[var(--ys-ink-muted)] hover:text-[var(--ys-ink)]"
        aria-label="关闭登录弹窗"
        @click="close"
      >
        ✕
      </button>
    </header>

    <form class="space-y-4 overflow-y-auto px-6 py-5" @submit.prevent="submitLogin">
      <div class="space-y-1.5">
        <label for="ys-login-user" class="block text-[0.8125rem] font-semibold text-[var(--ys-ink)]">
          用户名或邮箱
        </label>
        <input
          id="ys-login-user"
          v-model="loginInput"
          type="text"
          autocomplete="username"
          required
          autofocus
          class="w-full min-h-10 rounded-lg border border-[var(--ys-border)] bg-[var(--ys-canvas)] px-3.5 py-2 text-[0.9375rem] text-[var(--ys-ink)]"
        />
      </div>

      <div class="space-y-1.5">
        <label for="ys-login-pass" class="block text-[0.8125rem] font-semibold text-[var(--ys-ink)]">
          密码
        </label>
        <input
          id="ys-login-pass"
          v-model="passwordInput"
          type="password"
          autocomplete="current-password"
          required
          class="w-full min-h-10 rounded-lg border border-[var(--ys-border)] bg-[var(--ys-canvas)] px-3.5 py-2 text-[0.9375rem] text-[var(--ys-ink)]"
        />
      </div>

      <p
        v-if="errorMsg"
        role="alert"
        class="rounded-lg border border-red-400/40 bg-red-500/10 px-3.5 py-2 text-[0.8125rem] text-red-700 dark:text-red-300"
      >
        {{ errorMsg }}
      </p>

      <p class="flex flex-wrap justify-between gap-2 text-[0.8125rem] text-[var(--ys-ink-muted)]">
        <span>
          还没有账号？
          <a :href="`${DISCOURSE_URL}/signup`" class="font-semibold text-[var(--ys-emerald)]">注册新账号</a>
        </span>
        <a :href="`${DISCOURSE_URL}/password-reset`" class="text-[var(--ys-emerald)]">忘记密码？</a>
      </p>

      <div class="flex items-center justify-end gap-2 pt-2">
        <button type="button" class="ys-pill-outline" @click="close">取消</button>
        <button type="submit" class="ys-pill-pine" :disabled="submitting">
          {{ submitting ? "登录中..." : "立即登录" }}
        </button>
      </div>
    </form>
  </dialog>
</template>
