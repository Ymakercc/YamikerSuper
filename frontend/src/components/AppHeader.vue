<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref, watch } from "vue";
import { useRoute } from "vue-router";
import { DISCOURSE_URL } from "../config/discourse";
import { BRAND } from "../config/brand";
import {
  appState,
  announce,
  openAuthDialog,
  openComposerDialog,
  openSearchDialog,
  refreshBootstrap,
} from "../composables/useAppState";
import { clearDrafts } from "../composables/useDraft";
import { useColorScheme } from "../composables/useColorScheme";
import { discourseApi } from "../services/discourse";

const route = useRoute();
const { scheme, toggle } = useColorScheme();

function isNavActive(to: string): boolean {
  if (to === "/") return route.path === "/";
  return route.path === to || route.path.startsWith(`${to}/`);
}

async function handleLogout() {
  if (!appState.currentUser) return;
  menuOpen.value = false;
  try {
    await discourseApi.logout(appState.currentUser.username);
    clearDrafts();
    await refreshBootstrap();
    appState.sessionTick += 1;
    announce("已退出当前账号");
  } catch (e) {
    announce(e instanceof Error ? e.message : "退出失败，请重试", "error");
  }
}

const menuOpen = ref(false);
const menuRef = ref<HTMLElement | null>(null);
const menuButtonRef = ref<HTMLButtonElement | null>(null);

function onDocumentClick(e: MouseEvent) {
  if (!menuRef.value?.contains(e.target as Node)) menuOpen.value = false;
}

function onMenuEscape() {
  if (!menuOpen.value) return;
  menuOpen.value = false;
  menuButtonRef.value?.focus();
}

watch(() => route.fullPath, () => (menuOpen.value = false));
onMounted(() => document.addEventListener("click", onDocumentClick));
onBeforeUnmount(() => document.removeEventListener("click", onDocumentClick));
</script>

<template>
  <header
    class="sticky top-0 z-30 border-b border-[var(--ys-border)] backdrop-blur-md"
    style="background-color: var(--ys-header-bg)"
  >
    <div
      class="mx-auto flex min-h-[4.25rem] max-w-[70rem] items-center justify-between gap-2 px-4 sm:gap-4 sm:px-8"
    >
      <!-- Brand Wordmark matching Nano Banana 3 concept -->
      <RouterLink
        to="/"
        class="inline-flex shrink-0 items-center gap-2.5 text-[1.0625rem] font-bold tracking-[-0.03em] text-[var(--ys-ink)] no-underline"
      >
        <svg
          width="24"
          height="24"
          viewBox="0 0 28 28"
          fill="none"
          aria-hidden="true"
        >
          <path
            d="M14 2.5L23.5 8V20L14 25.5L4.5 20V8L14 2.5Z"
            stroke="var(--ys-emerald)"
            stroke-width="1.6"
            fill="color-mix(in oklab, var(--ys-emerald) 10%, transparent)"
          />
          <path
            d="M14 6.5V21.5M14 13.5L19 9.8M14 16.5L9.2 12.8"
            stroke="var(--ys-emerald)"
            stroke-width="1.6"
            stroke-linecap="round"
          />
        </svg>
        <span>{{ BRAND.name }}</span>
      </RouterLink>

      <!-- Centered minimal single-line navigation -->
      <nav
        aria-label="主导航"
        class="hidden items-center gap-1 md:flex"
      >
        <template v-for="(item, idx) in BRAND.nav" :key="item.to">
          <RouterLink
            :to="item.to"
            :aria-current="isNavActive(item.to) ? 'page' : undefined"
            class="rounded-full px-3.5 py-1.5 text-[0.9375rem] no-underline transition-colors"
            :class="
              isNavActive(item.to)
                ? 'font-semibold text-[var(--ys-ink)]'
                : 'font-medium text-[var(--ys-ink-muted)] hover:text-[var(--ys-ink)]'
            "
          >
            {{ item.label }}
          </RouterLink>
          <span
            v-if="idx < BRAND.nav.length - 1"
            aria-hidden="true"
            class="select-none text-[var(--ys-border-strong)]"
          >·</span>
        </template>
      </nav>

      <!-- Right utility bar: Pine pill CTA + Search + Color Scheme -->
      <div class="flex shrink-0 items-center gap-1 sm:gap-2">
        <button
          v-if="!appState.currentUser"
          type="button"
          class="ys-pill-pine"
          @click="openAuthDialog"
        >
          加入空间
        </button>
        <template v-else>
          <button
            type="button"
            class="ys-pill-pine"
            style="gap: 0"
            aria-label="发布经验"
            @click="openComposerDialog()"
          >
            发布<span class="hidden sm:inline">经验</span>
          </button>
          <RouterLink
            to="/inbox"
            class="relative inline-flex min-h-9 min-w-9 items-center justify-center rounded-full text-[var(--ys-ink-muted)] transition-colors hover:bg-[var(--ys-surface-soft)] hover:text-[var(--ys-ink)]"
            :aria-label="appState.unreadNotifications ? `通知，${appState.unreadNotifications} 条新的` : '通知'"
          >
            <svg
              width="18"
              height="18"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
              aria-hidden="true"
            >
              <path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9" />
              <path d="M10.3 21a2 2 0 0 0 3.4 0" />
            </svg>
            <span v-if="appState.unreadNotifications" class="ys-badge">
              {{ appState.unreadNotifications > 99 ? "99+" : appState.unreadNotifications }}
            </span>
          </RouterLink>
          <div ref="menuRef" class="relative" @keydown.esc="onMenuEscape">
            <button
              ref="menuButtonRef"
              type="button"
              class="inline-flex min-h-9 items-center gap-2 rounded-full border border-[var(--ys-border)] p-1 text-[0.8125rem] font-medium text-[var(--ys-ink-muted)] transition-colors hover:border-[var(--ys-border-strong)] hover:text-[var(--ys-ink)] sm:pr-3"
              :aria-expanded="menuOpen"
              aria-controls="ys-user-menu"
              :aria-label="`账号菜单：${appState.currentUser.name}`"
              @click="menuOpen = !menuOpen"
            >
              <img :src="appState.currentUser.avatar" alt="" class="h-7 w-7 rounded-full object-cover" />
              <span class="hidden max-w-[8rem] truncate sm:inline">{{ appState.currentUser.name }}</span>
            </button>
            <div
              v-if="menuOpen"
              id="ys-user-menu"
              class="absolute right-0 top-full mt-2 w-44 rounded-xl border border-[var(--ys-border)] bg-[var(--ys-surface)] p-1.5 text-[0.875rem] shadow-lg"
            >
              <div class="truncate px-3 py-2 text-[0.8125rem] text-[var(--ys-ink-muted)]">
                @{{ appState.currentUser.username }}
              </div>
              <RouterLink :to="`/members/${encodeURIComponent(appState.currentUser.username)}`" class="ys-menu-item">
                个人主页
              </RouterLink>
              <RouterLink
                :to="`/members/${encodeURIComponent(appState.currentUser.username)}?tab=bookmarks`"
                class="ys-menu-item"
              >
                我的收藏
              </RouterLink>
              <a
                :href="`${DISCOURSE_URL}/u/${encodeURIComponent(appState.currentUser.username)}/preferences/account`"
                class="ys-menu-item"
              >
                账号设置
              </a>
              <template v-if="appState.currentUser.admin">
                <RouterLink to="/manage/spaces" class="ys-menu-item">管理空间</RouterLink>
                <a :href="`${DISCOURSE_URL}/review`" class="ys-menu-item">审核举报</a>
              </template>
              <button type="button" class="ys-menu-item sm:hidden" @click="toggle">
                {{ scheme === "dark" ? "切换到浅色" : "切换到深色" }}
              </button>
              <button
                type="button"
                class="ys-menu-item"
                @click="handleLogout"
              >
                退出登录
              </button>
            </div>
          </div>
        </template>

        <button
          type="button"
          class="inline-flex min-h-9 min-w-9 items-center justify-center rounded-full text-[var(--ys-ink-muted)] transition-colors hover:bg-[var(--ys-surface-soft)] hover:text-[var(--ys-ink)]"
          aria-label="搜索社区内容"
          @click="openSearchDialog"
        >
          <svg
            width="18"
            height="18"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
            aria-hidden="true"
          >
            <circle cx="11" cy="11" r="8" />
            <path d="m21 21-4.3-4.3" />
          </svg>
        </button>

        <button
          type="button"
          class="inline-flex min-h-9 min-w-9 items-center justify-center rounded-full text-[var(--ys-ink-muted)] transition-colors hover:bg-[var(--ys-surface-soft)] hover:text-[var(--ys-ink)]"
          :class="{ 'max-sm:hidden': appState.currentUser }"
          :aria-label="scheme === 'dark' ? '切换到浅色模式' : '切换到深色模式'"
          @click="toggle"
        >
          <svg
            v-if="scheme === 'dark'"
            width="17"
            height="17"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
            aria-hidden="true"
          >
            <circle cx="12" cy="12" r="4" />
            <path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41" />
          </svg>
          <svg
            v-else
            width="17"
            height="17"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
            aria-hidden="true"
          >
            <path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z" />
          </svg>
        </button>
      </div>
    </div>

    <!-- Mobile horizontal nav strip (zero crowding, zero overflow) -->
    <nav
      aria-label="移动端导航"
      class="flex items-center gap-1 overflow-x-auto border-t border-[var(--ys-border)] px-4 py-1.5 md:hidden"
      style="scrollbar-width: none"
    >
      <RouterLink
        v-for="item in BRAND.nav"
        :key="item.to"
        :to="item.to"
        :aria-current="isNavActive(item.to) ? 'page' : undefined"
        class="shrink-0 rounded-full px-3 py-1.5 text-[0.8125rem] no-underline transition-colors"
        :class="
          isNavActive(item.to)
            ? 'bg-[var(--ys-emerald-soft)] font-semibold text-[var(--ys-emerald)]'
            : 'text-[var(--ys-ink-muted)]'
        "
      >
        {{ item.label }}
      </RouterLink>
    </nav>
  </header>
</template>
