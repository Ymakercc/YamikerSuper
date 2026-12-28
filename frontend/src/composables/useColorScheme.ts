import { ref } from "vue";

type Scheme = "light" | "dark";
const STORAGE_KEY = "yamikersuper_scheme";

function detectInitial(): Scheme {
  if (typeof window === "undefined") return "light";
  const saved = window.localStorage.getItem(STORAGE_KEY);
  if (saved === "light" || saved === "dark") return saved;
  return "light";
}

const scheme = ref<Scheme>(detectInitial());

function applyScheme(next: Scheme) {
  scheme.value = next;
  if (typeof document !== "undefined") {
    document.documentElement.dataset.scheme = next;
  }
}

applyScheme(scheme.value);

export function useColorScheme() {
  function toggle() {
    const next: Scheme = scheme.value === "dark" ? "light" : "dark";
    applyScheme(next);
    window.localStorage.setItem(STORAGE_KEY, next);
  }

  return { scheme, toggle };
}
