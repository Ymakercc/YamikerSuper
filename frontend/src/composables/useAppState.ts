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
  liveMessage: "",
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

export function announce(msg: string) {
  appState.liveMessage = "";
  requestAnimationFrame(() => {
    appState.liveMessage = msg;
  });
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
