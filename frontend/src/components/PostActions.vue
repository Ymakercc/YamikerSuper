<script setup lang="ts">
import { onBeforeUnmount, ref } from "vue";
import { flagReasons, type DiscoursePost } from "../services/discourse";

defineProps<{ post: DiscoursePost; canReply: boolean; deletable: boolean }>();
const emit = defineEmits<{ reply: []; edit: []; remove: []; flag: [] }>();

/** The first click asks for confirmation, a second click within a few seconds deletes. */
const confirming = ref(false);
let timer: ReturnType<typeof setTimeout> | undefined;

function onDelete() {
  clearTimeout(timer);
  if (confirming.value) {
    confirming.value = false;
    emit("remove");
    return;
  }
  confirming.value = true;
  timer = setTimeout(() => (confirming.value = false), 5000);
}

onBeforeUnmount(() => clearTimeout(timer));
</script>

<template>
  <div class="-ml-2 flex flex-wrap items-center text-[0.8125rem]">
    <button v-if="canReply" type="button" class="ys-text-button" @click="emit('reply')">回复</button>
    <button v-if="post.can_edit" type="button" class="ys-text-button" @click="emit('edit')">编辑</button>
    <button v-if="deletable" type="button" class="ys-text-button" :data-danger="confirming" @click="onDelete">
      {{ confirming ? "再点一次确认删除" : "删除" }}
    </button>
    <button v-if="flagReasons(post).length" type="button" class="ys-text-button" @click="emit('flag')">举报</button>
    <slot />
  </div>
</template>
