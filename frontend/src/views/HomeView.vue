<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import LoadError from "../components/LoadError.vue";
import { appState } from "../composables/useAppState";
import heroEmblem from "../assets/hero-emblem.png";
import { BRAND } from "../config/brand";
import { discourseApi, type TopicSummary } from "../services/discourse";

const featured = ref<TopicSummary | null>(null);
const topics = ref<TopicSummary[]>([]);
const loading = ref(true);
const error = ref("");

const streamTopics = computed(() => {
  if (!featured.value) return topics.value.slice(0, 5);
  return topics.value.filter((t) => t.id !== featured.value?.id).slice(0, 5);
});

async function loadHome() {
  loading.value = true;
  error.value = "";
  try {
    const data = await discourseApi.feed("all", "latest");
    featured.value = data.featured;
    topics.value = data.topics;
  } catch (e) {
    error.value = e instanceof Error ? e.message : "加载动态失败，请稍后重试";
  } finally {
    loading.value = false;
  }
}

watch(() => appState.sessionTick, loadHome);
onMounted(loadHome);
</script>

<template>
  <div>
    <!-- Asymmetric Editorial Hero matching approved Nano Banana 3 concept -->
    <section class="mx-auto max-w-[70rem] px-5 pt-10 pb-12 sm:px-8 sm:pt-16 sm:pb-16">
      <div class="grid items-center gap-10 lg:grid-cols-[minmax(0,1.15fr)_minmax(0,0.85fr)] lg:gap-12">
        <div class="min-w-0">
          <h1
            class="font-bold tracking-[-0.035em] text-[var(--ys-ink)]"
            style="font-size: var(--ys-fs-display); line-height: 1.08"
          >
            {{ BRAND.heroHeadline }}
          </h1>

          <p class="mt-5 max-w-[46ch] text-[0.9375rem] leading-[1.7] text-[var(--ys-ink-muted)] sm:text-[1rem]">
            {{ BRAND.heroSubtitle }}
          </p>

          <!-- Curator Signature matching concept -->
          <div class="mt-7 flex items-center gap-4">
            <span class="h-px w-8 bg-[var(--ys-border-strong)]" aria-hidden="true" />
            <div>
              <div class="text-[0.875rem] font-semibold text-[var(--ys-ink)]">
                Curated by {{ BRAND.curator }}
              </div>
              <div class="text-[0.8125rem] text-[var(--ys-ink-muted)]">
                {{ BRAND.curatorTitle }} · {{ BRAND.locationTag }}
              </div>
            </div>
          </div>

          <div class="mt-8 flex flex-wrap items-center gap-3">
            <RouterLink to="/wiki" class="ys-pill-outline">
              <span>探索知识库</span>
              <span aria-hidden="true">→</span>
            </RouterLink>
            <RouterLink to="/community" class="ys-pill-outline">
              浏览社区动态
            </RouterLink>
          </div>
        </div>

        <!-- Extracted 3D Emerald-Glass & Brushed-Silver Botanical Sculpture -->
        <div class="flex justify-center lg:justify-end">
          <img
            :src="heroEmblem"
            alt="YamikerSuper 翡翠玻璃与拉丝银环植物几何标志物"
            class="ys-emblem-img"
            width="325"
            height="330"
            fetchpriority="high"
          />
        </div>
      </div>
    </section>

    <!-- Lower Fold: Deep Pine Featured Essay + Hairline-Divided Editorial Feed -->
    <section class="border-t border-[var(--ys-border)]">
      <div class="mx-auto max-w-[70rem] px-5 py-10 sm:px-8 sm:py-12">
        <LoadError v-if="error" :message="error" @retry="loadHome" />

        <div
          v-else
          class="grid items-start gap-8 lg:gap-12"
          :class="{ 'lg:grid-cols-[minmax(0,0.88fr)_minmax(0,1.12fr)]': featured || loading }"
        >
          <!-- Deep Botanical Pine Featured Essay Card -->
          <RouterLink
            v-if="featured"
            :to="`/t/${featured.id}`"
            class="ys-featured-pine"
          >
            <div>
              <div class="text-[0.8125rem] font-semibold text-[#6ee7b7]">
                主理人精选长文
              </div>
              <h2 class="mt-3.5 text-[1.375rem] font-bold leading-[1.32] tracking-[-0.02em] text-white sm:text-[1.5rem]">
                {{ featured.title }}
              </h2>
              <p class="mt-3 line-clamp-2 text-[0.875rem] leading-relaxed text-[#c6dfd3]">
                {{ featured.excerpt }}
              </p>
            </div>

            <div class="flex items-center justify-between gap-4 border-t border-white/15 pt-4 text-[0.8125rem] text-[#a9cbbd]">
              <span class="ys-tabular">
                {{ featured.author_name }} · {{ featured.read_minutes }} 分钟阅读 · {{ featured.like_count }} 赞同
              </span>
              <svg
                width="18"
                height="18"
                viewBox="0 0 24 24"
                fill="none"
                stroke="#6ee7b7"
                stroke-width="1.75"
                stroke-linecap="round"
                stroke-linejoin="round"
                aria-hidden="true"
              >
                <path d="M11 20A7 7 0 0 1 9.8 6.1C15.5 5 17 4.48 19 2c1 2 2 4.18 2 8 0 5.5-4.78 10-10 10Z" />
                <path d="M2 21c0-3 1.85-5.36 5.08-6C9.5 14.52 12 13 13 12" />
              </svg>
            </div>
          </RouterLink>

          <div
            v-else-if="loading"
            class="h-60 animate-pulse rounded-2xl bg-[var(--ys-surface-soft)]"
            aria-hidden="true"
          />

          <!-- Unboxed Hairline-Divided Editorial Feed -->
          <div class="min-w-0">
            <div v-if="loading" class="space-y-4">
              <div
                v-for="n in 3"
                :key="n"
                class="h-16 animate-pulse rounded-lg bg-[var(--ys-surface-soft)]"
              />
            </div>

            <div v-else>
              <RouterLink
                v-for="item in streamTopics"
                :key="item.id"
                :to="`/t/${item.id}`"
                class="ys-ledger-row ys-stream-wrap"
              >
                <h3 class="ys-ledger-title text-[1.0625rem] font-semibold leading-snug text-[var(--ys-ink)] transition-colors">
                  {{ item.title }}
                </h3>
                <div class="ys-tabular mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-[0.8125rem] text-[var(--ys-ink-muted)]">
                  <span class="font-medium text-[var(--ys-ink)]">{{ item.author_name }}</span>
                  <span class="text-[var(--ys-emerald)]">{{ item.category_name }}</span>
                  <span>{{ item.read_minutes }} 分钟阅读</span>
                  <span>{{ item.reply_count }} 条讨论</span>
                </div>
              </RouterLink>

              <div class="mt-5 flex items-center justify-between text-[0.8125rem]">
                <RouterLink
                  to="/community"
                  class="font-semibold text-[var(--ys-emerald)] no-underline hover:underline underline-offset-4"
                >
                  进入讨论广场浏览全部主题 →
                </RouterLink>
                <RouterLink
                  to="/toolbox"
                  class="text-[var(--ys-ink-muted)] no-underline hover:text-[var(--ys-ink)]"
                >
                  查看 AI 工具箱
                </RouterLink>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  </div>
</template>
