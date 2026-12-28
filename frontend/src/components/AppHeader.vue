<script setup lang="ts">
import { useRoute } from "vue-router";
import { BRAND } from "../config/brand";
import {
  appState,
  announce,
  openAuthDialog,
  openComposerDialog,
  openSearchDialog,
  refreshBootstrap,
} from "../composables/useAppState";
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
  await discourseApi.logout(appState.currentUser.username);
  await refreshBootstrap();
  announce("已退出当前账号");
}
</script>

<template>
  <header
    class="sticky top-0 z-30 border-b border-[var(--ys-border)] backdrop-blur-md"
    style="background-color: var(--ys-header-bg)"
  >
    <div
      class="mx-auto flex min-h-[4.25rem] max-w-[70rem] items-center justify-between gap-4 px-5 sm:px-8"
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
      <div class="flex shrink-0 items-center gap-2">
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
            @click="openComposerDialog()"
          >
            发布经验
          </button>
          <button
            type="button"
            class="hidden min-h-9 rounded-full border border-[var(--ys-border)] px-3 text-[0.8125rem] font-medium text-[var(--ys-ink-muted)] transition-colors hover:border-[var(--ys-border-strong)] hover:text-[var(--ys-ink)] sm:inline-flex sm:items-center"
            :title="`已登录：${appState.currentUser.name}，点击退出`"
            @click="handleLogout"
          >
            {{ appState.currentUser.name }}
          </button>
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
