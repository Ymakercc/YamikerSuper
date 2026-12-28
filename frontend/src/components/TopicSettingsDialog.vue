<script setup lang="ts">
import { reactive, ref } from "vue";
import { TOOL_CATEGORIES, WIKI_TRACKS } from "../config/library";
import { announce } from "../composables/useAppState";
import { useNativeDialog } from "../composables/useDialog";
import { discourseApi } from "../services/discourse";

const dialogRef = ref<HTMLDialogElement | null>(null);
const { open, close, onClose, onPointerDown, onPointerUp } = useNativeDialog(dialogRef);

const form = reactive({
  id: 0,
  featured: false,
  read_minutes: "" as number | "",
  inWiki: false,
  wiki: { track: "mindset", order: 0 },
  inToolbox: false,
  tool: { category: "coding", pricing: "", verdict: "", url: "", pick: false },
});
const saving = ref(false);
const errorMsg = ref("");

async function show(topicId: number) {
  errorMsg.value = "";
  try {
    const s = await discourseApi.topicSettings(topicId);
    Object.assign(form, {
      id: s.id,
      featured: s.featured,
      read_minutes: s.read_minutes ?? "",
      inWiki: !!s.wiki,
      wiki: s.wiki ?? { track: "mindset", order: 0 },
      inToolbox: !!s.tool,
      tool: s.tool ?? { category: "coding", pricing: "", verdict: "", url: "", pick: false },
    });
    open();
  } catch (e) {
    announce(e instanceof Error ? e.message : "加载内容设置失败", "error");
  }
}
defineExpose({ show });

async function save() {
  saving.value = true;
  errorMsg.value = "";
  try {
    await discourseApi.saveTopicSettings({
      id: form.id,
      featured: form.featured,
      read_minutes: form.read_minutes === "" ? null : form.read_minutes,
      wiki: form.inWiki ? { track: form.wiki.track, order: form.wiki.order || 0 } : null,
      tool: form.inToolbox ? { ...form.tool, url: form.tool.url.trim() } : null,
    });
    announce("内容设置已保存");
    close();
  } catch (e) {
    errorMsg.value = e instanceof Error ? e.message : "保存失败，请稍后重试";
  } finally {
    saving.value = false;
  }
}
</script>

<template>
  <dialog
    ref="dialogRef"
    class="ys-dialog"
    closedby="any"
    aria-labelledby="ys-topic-settings-title"
    @close="onClose"
    @pointerdown="onPointerDown"
    @pointerup="onPointerUp"
  >
    <header class="border-b border-[var(--ys-border)] px-6 py-5">
      <h1 id="ys-topic-settings-title" class="text-[1.25rem] font-bold">内容设置</h1>
      <p class="mt-1 text-[0.8125rem] text-[var(--ys-ink-muted)]">决定这篇帖子出现在哪些页面。只有管理员能看到。</p>
    </header>
    <form class="space-y-5 overflow-y-auto px-6 py-5" @submit.prevent="save">
      <div class="flex flex-wrap items-end justify-between gap-4">
        <label class="flex items-center gap-2.5 font-semibold">
          <input v-model="form.featured" type="checkbox" /> 设为首页精选长文
        </label>
        <label class="block w-36 space-y-1.5">
          <span class="ys-label">阅读时长（分钟）</span>
          <input v-model.number="form.read_minutes" type="number" min="1" max="600" class="ys-field" />
        </label>
      </div>

      <fieldset class="space-y-3 border-t border-[var(--ys-border)] pt-4">
        <label class="flex items-center gap-2.5 font-semibold">
          <input v-model="form.inWiki" type="checkbox" /> 收进知识库
        </label>
        <div v-if="form.inWiki" class="grid gap-3 sm:grid-cols-[1fr_8rem]">
          <label class="block space-y-1.5">
            <span class="ys-label">栏目</span>
            <select v-model="form.wiki.track" class="ys-field">
              <option v-for="t in WIKI_TRACKS" :key="t.id" :value="t.id">{{ t.label }}</option>
            </select>
          </label>
          <label class="block space-y-1.5">
            <span class="ys-label">顺序（小的在前）</span>
            <input v-model.number="form.wiki.order" type="number" min="0" max="9999" class="ys-field" />
          </label>
        </div>
      </fieldset>

      <fieldset class="space-y-3 border-t border-[var(--ys-border)] pt-4">
        <label class="flex items-center gap-2.5 font-semibold">
          <input v-model="form.inToolbox" type="checkbox" /> 收进 AI 工具箱
        </label>
        <template v-if="form.inToolbox">
          <div class="grid gap-3 sm:grid-cols-2">
            <label class="block space-y-1.5">
              <span class="ys-label">分类</span>
              <select v-model="form.tool.category" class="ys-field">
                <option v-for="c in TOOL_CATEGORIES" :key="c.id" :value="c.id">{{ c.label }}</option>
              </select>
            </label>
            <label class="block space-y-1.5">
              <span class="ys-label">价格</span>
              <input v-model="form.tool.pricing" type="text" maxlength="40" placeholder="免费起步" class="ys-field" />
            </label>
          </div>
          <label class="block space-y-1.5">
            <span class="ys-label">一句话评价</span>
            <textarea v-model="form.tool.verdict" rows="2" maxlength="300" placeholder="留空时使用正文摘要" class="ys-field" />
          </label>
          <label class="block space-y-1.5">
            <span class="ys-label">官方网址</span>
            <input v-model="form.tool.url" type="url" maxlength="500" placeholder="https://" class="ys-field" />
          </label>
          <label class="flex items-center gap-2.5">
            <input v-model="form.tool.pick" type="checkbox" /> 主理人主力推荐
          </label>
        </template>
      </fieldset>

      <p v-if="errorMsg" role="alert" class="ys-form-error">{{ errorMsg }}</p>
      <div class="flex justify-end gap-2">
        <button type="button" class="ys-pill-outline" @click="close">取消</button>
        <button type="submit" class="ys-pill-pine" :disabled="saving">{{ saving ? "保存中..." : "保存" }}</button>
      </div>
    </form>
  </dialog>
</template>
