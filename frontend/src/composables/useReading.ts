import { onBeforeUnmount, type Ref, watch } from "vue";
import type { Router } from "vue-router";
import { discourseApi } from "../services/discourse";
import { appState } from "./useAppState";
import { refreshUnread } from "./useNotifications";

/** Stop counting when the reader has not touched the page for this long. */
const IDLE_AFTER = 3 * 60_000;
const FLUSH_EVERY = 60_000;
/** Posts that were read for the first time are reported sooner. */
const FIRST_FLUSH_AFTER = 5_000;

const sessionId = Array.from(crypto.getRandomValues(new Uint8Array(16)), (b) =>
  b.toString(16).padStart(2, "0")
).join("");

/**
 * Discourse counts topic views from this request; loading the topic's JSON is not enough.
 * It is the request that Discourse's own frontend sends, so check it after a Discourse upgrade.
 */
export function trackPageviews(router: Router) {
  let previous = document.referrer || null;
  router.afterEach((to, from, failure) => {
    if (failure || (to.path === from.path && from.matched.length)) return;
    const url = location.origin + to.fullPath;
    fetch("/srv/pv", {
      method: "POST",
      keepalive: true,
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        session_id: sessionId,
        url,
        referrer: previous,
        language: navigator.language,
        navigation: true,
        ...(to.name === "topic" ? { topic_id: Number(to.params.id) } : {}),
      }),
    }).catch(() => {});
    previous = url;
  });
}

/**
 * Reports how long the signed-in user reads each post. Discourse uses this for read state
 * and trust levels. Posts are found by their `data-post-number` attribute inside `root`.
 */
export function useReading(root: Ref<HTMLElement | null>, topicId: () => number | undefined) {
  const visible = new Set<number>();
  const seen = new Set<number>();
  let pending = new Map<number, number>();
  let topicTime = 0;
  let sinceFlush = 0;
  let hasNew = false;
  let activeTopic: number | undefined;
  let lastTick = Date.now();
  let lastActivity = Date.now();

  const observer = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      const number = Number((entry.target as HTMLElement).dataset.postNumber);
      if (entry.isIntersecting) visible.add(number);
      else visible.delete(number);
    }
  });

  function observePosts() {
    observer.disconnect();
    visible.clear();
    root.value?.querySelectorAll("[data-post-number]").forEach((el) => observer.observe(el));
  }
  const mutations = new MutationObserver(observePosts);

  function flush() {
    const id = activeTopic;
    if (id && pending.size && appState.currentUser) {
      discourseApi
        .reportReading(id, topicTime, pending)
        .then(refreshUnread)
        .catch(() => {});
    }
    pending = new Map();
    topicTime = 0;
    sinceFlush = 0;
    hasNew = false;
  }

  function tick() {
    const now = Date.now();
    // A sleeping laptop or a throttled tab must not count as reading time.
    const elapsed = Math.min(now - lastTick, 2_000);
    lastTick = now;
    if (document.visibilityState !== "visible" || now - lastActivity > IDLE_AFTER) return;
    if (!activeTopic || !visible.size) return;

    topicTime += elapsed;
    sinceFlush += elapsed;
    for (const number of visible) {
      pending.set(number, (pending.get(number) ?? 0) + elapsed);
      if (!seen.has(number)) {
        seen.add(number);
        hasNew = true;
      }
    }
    if (sinceFlush >= (hasNew ? FIRST_FLUSH_AFTER : FLUSH_EVERY)) flush();
  }

  const onActivity = () => (lastActivity = Date.now());
  const onHidden = () => document.visibilityState === "hidden" && flush();
  const activityEvents = ["scroll", "pointermove", "pointerdown", "keydown"] as const;

  const timer = setInterval(tick, 1_000);
  document.addEventListener("visibilitychange", onHidden);
  activityEvents.forEach((e) => addEventListener(e, onActivity, { passive: true }));

  watch(
    [root, topicId],
    ([el, id]) => {
      if (id !== activeTopic) {
        flush();
        seen.clear();
        activeTopic = id;
      }
      mutations.disconnect();
      if (el) mutations.observe(el, { childList: true, subtree: true });
      observePosts();
    },
    { flush: "post", immediate: true }
  );

  onBeforeUnmount(() => {
    flush();
    clearInterval(timer);
    observer.disconnect();
    mutations.disconnect();
    document.removeEventListener("visibilitychange", onHidden);
    activityEvents.forEach((e) => removeEventListener(e, onActivity));
  });
}
