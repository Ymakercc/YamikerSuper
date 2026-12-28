import { reactive } from "vue";
import {
  discourseApi,
  type CurrentUser,
  type SpaceItem,
} from "../services/discourse";

export const appState = reactive({
  initialized: false,
  loading: false,
  currentUser: null as CurrentUser | null,
  spaces: [] as SpaceItem[],
  stats: { discussions: 0, wiki: 0, tools: 0 },
  unreadNotifications: 0,
  toast: null as { id: number; message: string; kind: "info" | "error" } | null,
  /** Changes on login and logout, so that views reload what this user may see. */
  sessionTick: 0,
  authModalTick: 0,
  composerModalTick: 0,
  composerDefaultCategoryId: null as number | null,
  searchModalTick: 0,
});

export async function refreshBootstrap() {
  appState.loading = true;
  try {
    const data = await discourseApi.bootstrap();
    appState.currentUser = data.current_user;
    appState.spaces = data.spaces;
    appState.stats = data.stats;
    appState.initialized = true;
  } finally {
    appState.loading = false;
  }
}

let toastId = 0;
let toastTimer: ReturnType<typeof setTimeout> | undefined;

/** Shows a short message on screen. Screen readers read it out as well. */
export function announce(message: string, kind: "info" | "error" = "info") {
  toastId += 1;
  appState.toast = { id: toastId, message, kind };
  clearTimeout(toastTimer);
  toastTimer = setTimeout(dismissToast, kind === "error" ? 8000 : 4000);
}

export function dismissToast() {
  appState.toast = null;
}

export function openAuthDialog() {
  appState.authModalTick += 1;
}

export function openComposerDialog(categoryId?: number) {
  if (!appState.currentUser) {
    openAuthDialog();
    announce("请先登录账号后再发布内容");
    return;
  }
  appState.composerDefaultCategoryId = categoryId ?? null;
  appState.composerModalTick += 1;
}

export function openSearchDialog() {
  appState.searchModalTick += 1;
}
