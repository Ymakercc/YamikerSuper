<script setup lang="ts">
import heroEmblem from "../assets/hero-emblem.png";
import { BRAND } from "../config/brand";
import { appState } from "../composables/useAppState";
</script>

<template>
  <div class="mx-auto max-w-[60rem] px-5 py-10 sm:px-8 sm:py-16">
    <div class="grid items-center gap-10 md:grid-cols-[minmax(0,1.2fr)_minmax(0,0.8fr)]">
      <div>
        <h1
          class="font-bold tracking-[-0.035em] text-[var(--ys-ink)]"
          style="font-size: var(--ys-fs-display); line-height: 1.1"
        >
          关于 {{ BRAND.name }}
        </h1>
        <p class="mt-5 max-w-[54ch] text-[0.9375rem] leading-[1.8] text-[var(--ys-ink-muted)]">
          {{ BRAND.name }} 是由 {{ BRAND.curator }} 发起的个人品牌 AI 实践社区。现阶段聚焦于帮助在校大学生建立扎实的 AI 思维、掌握真正提效的工具工作流并完成第一个公开作品；随着成员成长，也将同步开放面向社会开发者的工程进阶与开源共建板块。
        </p>

        <div class="mt-8 grid grid-cols-3 gap-4 border-y border-[var(--ys-border)] py-5">
          <div>
            <div class="ys-tabular text-[1.5rem] font-bold text-[var(--ys-ink)]">
              {{ appState.stats.discussions }}
            </div>
            <div class="text-[0.8125rem] text-[var(--ys-ink-muted)]">社区主题</div>
          </div>
          <div>
            <div class="ys-tabular text-[1.5rem] font-bold text-[var(--ys-ink)]">
              {{ appState.stats.wiki }}
            </div>
            <div class="text-[0.8125rem] text-[var(--ys-ink-muted)]">知识库手册</div>
          </div>
          <div>
            <div class="ys-tabular text-[1.5rem] font-bold text-[var(--ys-ink)]">
              {{ appState.stats.tools }}
            </div>
            <div class="text-[0.8125rem] text-[var(--ys-ink-muted)]">精选工具</div>
          </div>
        </div>

        <div class="mt-8 flex flex-wrap gap-3">
          <RouterLink to="/wiki" class="ys-pill-pine">阅读新手知识库</RouterLink>
          <RouterLink to="/community" class="ys-pill-outline">加入社区讨论</RouterLink>
        </div>
      </div>

      <div class="flex justify-center">
        <img
          :src="heroEmblem"
          alt="YamikerSuper 翡翠玻璃植物几何标志物"
          class="ys-emblem-img max-w-[17rem]"
          width="325"
          height="330"
        />
      </div>
    </div>

    <section class="mt-14 border-t border-[var(--ys-border)] pt-10">
      <h2 class="text-[1.25rem] font-bold text-[var(--ys-ink)]">社区三个坚持</h2>
      <div class="mt-6 grid gap-8 sm:grid-cols-3">
        <div>
          <h3 class="text-[0.9375rem] font-bold text-[var(--ys-emerald)]">先思考，再调用</h3>
          <p class="mt-2 text-[0.9375rem] leading-relaxed text-[var(--ys-ink-muted)]">
            拒绝无脑转发 AI 焦虑新闻，把时间花在问题拆解、边界定义与交叉验证上。
          </p>
        </div>
        <div>
          <h3 class="text-[0.9375rem] font-bold text-[var(--ys-emerald)]">用真实作品说话</h3>
          <p class="mt-2 text-[0.9375rem] leading-relaxed text-[var(--ys-ink-muted)]">
            一篇扎实的论文精读笔记、一个解决身边痛点的小脚本，都比空洞概念更有价值。
          </p>
        </div>
        <div>
          <h3 class="text-[0.9375rem] font-bold text-[var(--ys-emerald)]">开放与长期沉淀</h3>
          <p class="mt-2 text-[0.9375rem] leading-relaxed text-[var(--ys-ink-muted)]">
            底层基于开源 Discourse 持久化每一条优质讨论，前端遵循现代 Web 标准持续演进。
          </p>
        </div>
      </div>
    </section>
  </div>
</template>
