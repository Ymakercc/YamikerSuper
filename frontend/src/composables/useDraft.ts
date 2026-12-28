import { ref, watch, type Ref } from "vue";
import { appState } from "./useAppState";

const PREFIX = "ys-draft:";

/**
 * Text that survives a reload. It is stored in this browser only, for the signed-in user,
 * and removed when it becomes empty or when the user signs out.
 */
export function useDraft(name: () => string): Ref<string> {
  const text = ref("");
  const key = () => (appState.currentUser ? `${PREFIX}${appState.currentUser.id}:${name()}` : null);
  let loading = false;

  watch(
    key,
    (current, previous) => {
      const stored = current ? read(current) : "";
      // Keep what a visitor typed before signing in.
      if (!stored && !previous && text.value) {
        if (current) write(current, text.value);
        return;
      }
      loading = true;
      text.value = stored;
      loading = false;
    },
    { immediate: true }
  );
  watch(
    text,
    (value) => {
      const current = key();
      if (current && !loading) write(current, value);
    },
    { flush: "sync" }
  );
  return text;
}

export function clearDrafts() {
  try {
    for (const key of Object.keys(localStorage)) {
      if (key.startsWith(PREFIX)) localStorage.removeItem(key);
    }
  } catch {
    // Storage is blocked, so there are no drafts.
  }
}

function read(key: string): string {
  try {
    return localStorage.getItem(key) ?? "";
  } catch {
    return "";
  }
}

function write(key: string, value: string) {
  try {
    if (value) localStorage.setItem(key, value);
    else localStorage.removeItem(key);
  } catch {
    // Storage is full or blocked: the text stays in the form.
  }
}
