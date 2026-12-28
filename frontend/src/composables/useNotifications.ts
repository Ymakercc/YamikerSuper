import { watch } from "vue";
import { discourseApi, htmlToText, type DiscourseNotification } from "../services/discourse";
import { appState } from "./useAppState";

const POLL_EVERY = 60_000;

export async function refreshUnread() {
  if (!appState.currentUser) {
    appState.unreadNotifications = 0;
    return;
  }
  try {
    appState.unreadNotifications = await discourseApi.unreadNotifications();
  } catch {
    // The badge is not important enough for an error message. The next poll tries again.
  }
}

/** Keeps the unread badge up to date while the page is visible. */
export function watchNotifications() {
  watch(() => appState.currentUser?.id, refreshUnread);
  const refreshIfVisible = () => {
    if (document.visibilityState === "visible" && appState.currentUser) refreshUnread();
  };
  setInterval(refreshIfVisible, POLL_EVERY);
  document.addEventListener("visibilitychange", refreshIfVisible);
}

/** Discourse merges several replies in one topic and puts "3 replies" where the name was. */
const replies = (single: string) => (who: string, data: Record<string, unknown>) =>
  Number(data.count) > 1 ? `你关注的讨论有 ${Number(data.count)} 条新回复` : `${who} ${single}`;

const MESSAGES: Record<number, (who: string, data: Record<string, unknown>) => string> = {
  1: (who) => `${who} 提到了你`,
  2: replies("回复了你"),
  3: (who) => `${who} 引用了你的内容`,
  4: (who) => `${who} 编辑了你的帖子`,
  5: (who, data) =>
    Number(data.count) > 1 ? `${who} 等 ${Number(data.count)} 人赞同了你` : `${who} 赞同了你`,
  6: (who) => `${who} 给你发了私信`,
  7: (who) => `${who} 邀请你加入私信`,
  9: replies("发表了新回复"),
  11: (who) => `${who} 链接了你的帖子`,
  12: (_, data) => `你获得了徽章“${data.badge_name ?? ""}”`,
  13: (who) => `${who} 邀请你参与讨论`,
  15: (who, data) => `${who} 提到了你所在的群组 ${data.group_name ?? ""}`,
  17: (who) => `${who} 发布了新主题`,
  19: (who, data) => `${who} 赞同了你的 ${data.count ?? "多"} 条内容`,
  20: () => "你提交的内容已通过审核",
  24: () => "收藏提醒",
  36: (who) => `${who} 在你关注的空间发布了内容`,
};

export function describeNotification(n: DiscourseNotification): { text: string; topic: string; to: string | null } {
  const data = n.data;
  const who = String(data.display_username ?? data.original_username ?? data.username ?? "有人");
  return {
    text: MESSAGES[n.notification_type]?.(who, data) ?? "你有一条新通知",
    topic: typeof data.topic_title === "string" ? htmlToText(data.topic_title) : "",
    to: n.topic_id ? `/t/${n.topic_id}${n.post_number ? `/${n.post_number}` : ""}` : null,
  };
}
