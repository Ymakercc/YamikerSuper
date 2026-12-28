<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import LoadError from "../components/LoadError.vue";
import { DISCOURSE_URL } from "../config/discourse";
import { announce, appState, refreshBootstrap } from "../composables/useAppState";
import { discourseApi, type SpaceSettings } from "../services/discourse";

const spaces = ref<SpaceSettings[]>([]);
const loading = ref(true);
const error = ref("");
const savingId = ref<number | null>(null);

const groups = computed(() => [...new Set(spaces.value.filter((s) => s.enabled).map((s) => s.group))]);

async function load() {
  if (!appState.currentUser?.admin) {
    loading.value = !appState.initialized;
    return;
  }
  loading.value = true;
  error.value = "";
  try {
    const list = await discourseApi.spaceSettings();
    spaces.value = list.sort((a, b) => Number(b.enabled) - Number(a.enabled) || a.order - b.order);
  } catch (e) {
    error.value = e instanceof Error ? e.message : "加载空间失败";
  } finally {
    loading.value = false;
  }
}

async function save(space: SpaceSettings) {
  savingId.value = space.id;
  try {
    Object.assign(space, await discourseApi.saveSpaceSettings(space));
    announce(`“${space.name}”已保存`);
    refreshBootstrap().catch(() => {});
  } catch (e) {
    announce(e instanceof Error ? e.message : "保存失败，请稍后重试", "error");
  } finally {
    savingId.value = null;
  }
}

watch([() => appState.initialized, () => appState.currentUser?.id], load);
onMounted(load);
</script>

<template>
  <div class="mx-auto max-w-[50rem] px-5 py-8 sm:px-8 sm:py-12">
    <header class="border-b border-[var(--ys-border)] pb-6">
      <h1 class="text-[1.75rem] font-bold tracking-[-0.03em] sm:text-[2.125rem]">管理空间</h1>
      <p class="mt-2 max-w-[58ch] text-[var(--ys-ink-muted)]">
        选择哪些分类显示在讨论广场，以及它们的分组和顺序。分类的名称、说明和权限在
        <a :href="`${DISCOURSE_URL}/categories`" class="text-[var(--ys-emerald)]">Discourse 分类页</a>修改。
      </p>
    </header>

    <div v-if="loading" class="mt-6 space-y-3">
      <div v-for="n in 4" :key="n" class="h-16 animate-pulse rounded-lg bg-[var(--ys-surface-soft)]" />
    </div>
    <p v-else-if="!appState.currentUser?.admin" class="py-16 text-center text-[var(--ys-ink-muted)]">
      只有管理员可以管理空间。
    </p>
    <LoadError v-else-if="error" class="mt-6" :message="error" @retry="load" />
    <template v-else>
      <datalist id="ys-space-groups">
        <option v-for="g in groups" :key="g" :value="g" />
      </datalist>
      <form
        v-for="space in spaces"
        :key="space.id"
        class="flex flex-wrap items-end gap-3 border-b border-[var(--ys-border)] py-4"
        @submit.prevent="save(space)"
      >
        <label class="flex min-w-[12rem] flex-1 items-center gap-2.5 self-center">
          <input v-model="space.enabled" type="checkbox" />
          <span>
            <span class="font-semibold">{{ space.name }}</span>
            <span v-if="space.restricted" class="ml-2 text-[0.8125rem] text-[var(--ys-ink-muted)]">仅部分成员可见</span>
          </span>
        </label>
        <template v-if="space.enabled">
          <label class="block w-44 space-y-1">
            <span class="ys-label">分组</span>
            <input v-model="space.group" type="text" required maxlength="40" list="ys-space-groups" class="ys-field" />
          </label>
          <label class="block w-20 space-y-1">
            <span class="ys-label">顺序</span>
            <input v-model.number="space.order" type="number" min="0" max="9999" class="ys-field" />
          </label>
        </template>
        <button type="submit" class="ys-pill-outline" :disabled="savingId === space.id" :aria-label="`保存 ${space.name}`">
          {{ savingId === space.id ? "保存中..." : "保存" }}
        </button>
      </form>
    </template>
  </div>
</template>
