<script setup lang="ts">
import { onMounted } from "vue";
import AppHeader from "./components/AppHeader.vue";
import AuthDialog from "./components/AuthDialog.vue";
import ComposerDialog from "./components/ComposerDialog.vue";
import SearchDialog from "./components/SearchDialog.vue";
import { BRAND } from "./config/brand";
import { appState, refreshBootstrap } from "./composables/useAppState";

onMounted(() => {
  refreshBootstrap().catch(() => {
    // Handled gracefully per view if Discourse is starting up
  });
});
</script>

<template>
  <div class="min-h-dvh flex flex-col bg-[var(--ys-canvas)] text-[var(--ys-ink)]">
    <a href="#main-content" class="ys-sr-only fixed top-3 left-3 z-50 ys-pill-pine">
      跳至正文内容
    </a>

    <div class="ys-sr-only" aria-live="polite">{{ appState.liveMessage }}</div>

    <AppHeader />

    <main id="main-content" tabindex="-1" class="flex-1 outline-none">
      <RouterView />
    </main>

    <footer class="mt-16 border-t border-[var(--ys-border)]">
      <div
        class="mx-auto flex max-w-[70rem] flex-wrap items-center justify-between gap-3 px-5 py-6 text-[0.8125rem] text-[var(--ys-ink-muted)] sm:px-8"
      >
        <span>{{ BRAND.footerNote }}</span>
        <div class="flex items-center gap-4">
          <span>{{ BRAND.footerStatus }}</span>
          <a
            href="http://localhost:3000/admin"
            target="_blank"
            rel="noopener noreferrer"
            class="underline-offset-4 hover:text-[var(--ys-emerald)] hover:underline"
          >
            Discourse 后台
          </a>
        </div>
      </div>
    </footer>

    <AuthDialog />
    <ComposerDialog />
    <SearchDialog />
  </div>
</template>
