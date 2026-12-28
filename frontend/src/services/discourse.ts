export interface SpaceItem {
  id: number;
  name: string;
  slug: string;
  description: string;
  topic_count: number;
  group: string;
  order: number;
  can_create_topic: boolean;
}

export interface CurrentUser {
  id: number;
  username: string;
  name: string;
  admin: boolean;
  avatar: string;
}

export interface BootstrapResponse {
  site_title: string;
  csrf_token: string;
  current_user: CurrentUser | null;
  spaces: SpaceItem[];
  stats: {
    discussions: number;
    wiki: number;
    tools: number;
  };
}

export interface TopicSummary {
  id: number;
  title: string;
  slug: string;
  excerpt: string;
  category_id: number;
  category_name: string;
  category_slug: string;
  author_username: string;
  author_name: string;
  author_avatar: string | null;
  posts_count: number;
  reply_count: number;
  like_count: number;
  views: number;
  created_at: string;
  bumped_at: string;
  featured: boolean;
  read_minutes: number;
  is_wiki: boolean;
  is_tool: boolean;
}

export interface WikiGuide {
  id: number;
  title: string;
  slug: string;
  excerpt: string;
  track: "mindset" | "study" | "dev" | string;
  order: number;
  read_minutes: number;
  author_name: string;
  reply_count: number;
  like_count: number;
  updated_at: string;
}

export interface ToolboxItem {
  id: number;
  name: string;
  slug: string;
  category: "coding" | "research" | "efficiency" | string;
  pricing: string;
  verdict: string;
  external_url: string;
  is_pick: boolean;
  author_name: string;
  reply_count: number;
  like_count: number;
  excerpt: string;
}

export interface DiscoursePost {
  id: number;
  username: string;
  name: string;
  avatar_template: string;
  created_at: string;
  cooked: string;
  post_number: number;
  topic_id: number;
  updated_at?: string;
  version?: number;
  raw?: string;
  can_edit?: boolean;
  can_delete?: boolean;
  deleted_at?: string | null;
  user_deleted?: boolean;
  reply_to_post_number?: number | null;
  reply_to_user?: { username: string; name?: string | null };
  actions_summary?: Array<{
    id: number;
    count?: number;
    acted?: boolean;
    can_act?: boolean;
    can_undo?: boolean;
  }>;
}

export interface TopicDetailResponse {
  id: number;
  title: string;
  slug: string;
  category_id: number;
  created_at: string;
  views: number;
  like_count: number;
  posts_count: number;
  closed?: boolean;
  archived?: boolean;
  bookmarks?: Array<{ id: number; bookmarkable_id: number; bookmarkable_type: string }>;
  details?: { can_edit?: boolean; can_delete?: boolean; can_create_post?: boolean };
  post_stream: {
    posts: DiscoursePost[];
    /** Ids of every visible post in order. `posts` only holds the first page. */
    stream: number[];
  };
}

export interface FeedResponse {
  featured: TopicSummary | null;
  topics: TopicSummary[];
  total: number;
  has_more: boolean;
}

/** Discourse holds some posts for review: they are accepted but not visible yet. */
export type PublishResult = { status: "published"; post: DiscoursePost } | { status: "pending" };

export interface SearchResultTopic {
  id: number;
  title: string;
  slug: string;
  posts_count: number;
  created_at: string;
}

export interface SearchResponse {
  topics?: SearchResultTopic[];
  posts?: Array<{ id: number; topic_id: number; blurb: string; username: string }>;
}

export interface LoginResponse {
  user?: { username: string; name: string };
  error?: string;
  reason?: string;
  totp_enabled?: boolean;
  backup_enabled?: boolean;
  security_key_enabled?: boolean;
}

/** Discourse's numbers for the kinds of codes that the login form accepts. */
export const SECOND_FACTOR = { totp: 1, backupCode: 2 } as const;

export interface DiscourseNotification {
  id: number;
  notification_type: number;
  read: boolean;
  created_at: string;
  topic_id: number | null;
  post_number: number | null;
  data: Record<string, unknown>;
}

export interface MemberProfile {
  id: number;
  username: string;
  name: string | null;
  avatar_template: string;
  title?: string | null;
  bio_cooked?: string | null;
  created_at?: string;
  website?: string | null;
  website_name?: string | null;
  location?: string | null;
  profile_hidden?: boolean;
}

export interface MemberStats {
  topic_count: number;
  post_count: number;
  likes_received: number;
  days_visited: number;
}

/** One row on a member's page: a topic, a reply or a bookmark. */
export interface MemberEntry {
  key: string;
  title: string;
  excerpt: string;
  created_at: string;
  to: string;
}

export interface UploadedImage {
  original_filename: string;
  short_url: string;
  width: number | null;
  height: number | null;
}

export interface TopicSettings {
  id: number;
  featured: boolean;
  read_minutes: number | null;
  wiki: { track: string; order: number } | null;
  tool: { category: string; pricing: string; verdict: string; url: string; pick: boolean } | null;
}

export interface SpaceSettings {
  id: number;
  name: string;
  slug: string;
  restricted: boolean;
  enabled: boolean;
  group: string;
  order: number;
}

let cachedCsrfToken = "";

export function setCsrfToken(token: string) {
  if (token) cachedCsrfToken = token;
}

async function ensureCsrfToken(): Promise<string> {
  if (cachedCsrfToken) return cachedCsrfToken;
  const res = await fetch("/session/csrf.json", {
    credentials: "include",
    headers: { Accept: "application/json", "X-Requested-With": "XMLHttpRequest" },
  });
  if (res.ok) {
    const data = (await res.json()) as { csrf?: string };
    if (data.csrf) {
      cachedCsrfToken = data.csrf;
      return cachedCsrfToken;
    }
  }
  return "";
}

async function requestJson<T>(url: string, init?: RequestInit, isRetry = false): Promise<T> {
  const headers: Record<string, string> = {
    Accept: "application/json",
    "X-Requested-With": "XMLHttpRequest",
    ...(init?.headers as Record<string, string> | undefined),
  };

  if (init?.method && init.method !== "GET") {
    const token = await ensureCsrfToken();
    if (token) headers["X-CSRF-Token"] = token;
  }

  const res = await fetch(url, {
    credentials: "include",
    ...init,
    headers,
  });

  if (!res.ok) {
    const text = await res.text().catch(() => "");
    // The session's token has changed since it was cached: fetch a new one and try once more.
    if (res.status === 403 && text.includes("BAD CSRF") && !isRetry) {
      cachedCsrfToken = "";
      return requestJson<T>(url, init, true);
    }

    let msg = `请求失败 (${res.status})`;
    try {
      const errData = JSON.parse(text) as { error?: string; errors?: string[] };
      if (errData.error) msg = errData.error;
      else if (errData.errors?.length) msg = errData.errors.join("；");
    } catch {
      // ignore non-json errors
    }
    throw new Error(msg);
  }

  // Some endpoints, such as deleting a post, answer with an empty body.
  const body = await res.text();
  return (body.trim() ? JSON.parse(body) : undefined) as T;
}

function sendJson<T>(method: "POST" | "PUT" | "DELETE", url: string, body?: unknown): Promise<T> {
  return requestJson<T>(url, {
    method,
    headers: { "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

async function publish(payload: Record<string, unknown>): Promise<PublishResult> {
  const res = await sendJson<DiscoursePost & { action?: string }>("POST", "/posts.json", payload);
  return res.action === "enqueued" ? { status: "pending" } : { status: "published", post: res };
}

export const discourseApi = {
  async bootstrap(): Promise<BootstrapResponse> {
    const data = await requestJson<BootstrapResponse>("/yamiker/bootstrap.json");
    setCsrfToken(data.csrf_token);
    return data;
  },

  async feed(space = "all", sort: "latest" | "top" = "latest", page = 0): Promise<FeedResponse> {
    const q = new URLSearchParams({ space, sort, page: String(page) });
    return requestJson(`/yamiker/feed.json?${q.toString()}`);
  },

  async wiki(): Promise<{ guides: WikiGuide[] }> {
    return requestJson("/yamiker/wiki.json");
  },

  async toolbox(): Promise<{ tools: ToolboxItem[] }> {
    return requestJson("/yamiker/toolbox.json");
  },

  async topic(id: number): Promise<TopicDetailResponse> {
    return requestJson(`/t/${Number(id)}.json`);
  },

  async topicPosts(topicId: number, postIds: number[]): Promise<DiscoursePost[]> {
    const q = new URLSearchParams(postIds.map((id) => ["post_ids[]", String(id)]));
    const res = await requestJson<Pick<TopicDetailResponse, "post_stream">>(
      `/t/${Number(topicId)}/posts.json?${q.toString()}`
    );
    return res.post_stream.posts;
  },

  async search(term: string): Promise<SearchResponse> {
    const q = new URLSearchParams({ q: term });
    return requestJson(`/search.json?${q.toString()}`);
  },

  async login(
    login: string,
    password: string,
    secondFactor?: { token: string; method: number }
  ): Promise<LoginResponse> {
    const body = new URLSearchParams({ login, password });
    if (secondFactor) {
      body.set("second_factor_token", secondFactor.token);
      body.set("second_factor_method", String(secondFactor.method));
    }
    return requestJson("/session", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8" },
      body: body.toString(),
    });
  },

  async logout(username: string): Promise<void> {
    await requestJson(`/session/${encodeURIComponent(username)}.json`, {
      method: "DELETE",
    });
    cachedCsrfToken = "";
  },

  async createTopic(payload: { title: string; raw: string; category: number }): Promise<PublishResult> {
    return publish(payload);
  },

  async createReply(payload: {
    topic_id: number;
    raw: string;
    reply_to_post_number?: number;
  }): Promise<PublishResult> {
    return publish(payload);
  },

  async post(id: number): Promise<DiscoursePost> {
    return requestJson(`/posts/${id}.json`);
  },

  /** `originalRaw` lets Discourse refuse the edit when somebody else has changed the post. */
  async updatePost(id: number, raw: string, originalRaw: string, title?: string): Promise<DiscoursePost> {
    const res = await sendJson<{ post: DiscoursePost }>("PUT", `/posts/${id}.json`, {
      ...(title === undefined ? {} : { title }),
      post: { raw, original_text: originalRaw },
    });
    return res.post;
  },

  async deletePost(id: number): Promise<void> {
    await sendJson("DELETE", `/posts/${id}.json`);
  },

  async deleteTopic(id: number): Promise<void> {
    await sendJson("DELETE", `/t/${id}.json`);
  },

  async likePost(postId: number): Promise<DiscoursePost> {
    return sendJson("POST", "/post_actions.json", {
      id: postId,
      post_action_type_id: LIKE_ACTION,
    });
  },

  async unlikePost(postId: number): Promise<DiscoursePost> {
    return sendJson("DELETE", `/post_actions/${postId}.json?post_action_type_id=${LIKE_ACTION}`);
  },

  async flagPost(postId: number, typeId: number, message?: string): Promise<DiscoursePost> {
    return sendJson("POST", "/post_actions.json", {
      id: postId,
      post_action_type_id: typeId,
      ...(message ? { message } : {}),
    });
  },

  async bookmarkTopic(topicId: number): Promise<number> {
    const res = await sendJson<{ id: number }>("POST", "/bookmarks.json", {
      bookmarkable_id: topicId,
      bookmarkable_type: "Topic",
    });
    return res.id;
  },

  async removeBookmark(id: number): Promise<void> {
    await sendJson("DELETE", `/bookmarks/${id}.json`);
  },

  async uploadImage(file: File): Promise<UploadedImage> {
    const body = new FormData();
    body.set("upload_type", "composer");
    body.set("file", file);
    return requestJson("/uploads.json", { method: "POST", body });
  },

  async preview(raw: string): Promise<string> {
    return (await sendJson<{ cooked: string }>("POST", "/yamiker/preview.json", { raw })).cooked;
  },

  /** Tells Discourse how long each post was on screen, in milliseconds. */
  async reportReading(topicId: number, topicTime: number, timings: Map<number, number>): Promise<void> {
    const body = new URLSearchParams({ topic_id: String(topicId), topic_time: String(topicTime) });
    for (const [postNumber, ms] of timings) body.set(`timings[${postNumber}]`, String(ms));
    await requestJson("/topics/timings", {
      method: "POST",
      keepalive: true,
      headers: {
        "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8",
        "Discourse-Background": "true",
        "X-SILENCE-LOGGER": "true",
      },
      body: body.toString(),
    });
  },

  async unreadNotifications(): Promise<number> {
    const res = await requestJson<{ unread_notifications: number }>("/notifications/totals.json");
    return res.unread_notifications;
  },

  /** Also marks the notifications as seen, which resets the unread count. */
  async notifications(): Promise<DiscourseNotification[]> {
    const res = await requestJson<{ notifications: DiscourseNotification[] }>(
      "/notifications.json?recent=true&limit=60"
    );
    return res.notifications;
  },

  async markNotificationsRead(id?: number): Promise<void> {
    await sendJson("PUT", "/notifications/mark-read.json", id === undefined ? {} : { id });
  },

  async member(username: string): Promise<MemberProfile> {
    const res = await requestJson<{ user: MemberProfile }>(`/u/${encodeURIComponent(username)}.json`);
    return res.user;
  },

  async memberStats(username: string): Promise<MemberStats> {
    const res = await requestJson<{ user_summary: MemberStats }>(
      `/u/${encodeURIComponent(username)}/summary.json`
    );
    return res.user_summary;
  },

  async memberTopics(username: string, page: number): Promise<{ entries: MemberEntry[]; more: boolean }> {
    const res = await requestJson<{
      topic_list: {
        more_topics_url?: string;
        topics: Array<{ id: number; title: string; created_at: string; excerpt?: string }>;
      };
    }>(`/topics/created-by/${encodeURIComponent(username)}.json?page=${page}`);
    return {
      entries: res.topic_list.topics.map((t) => ({
        key: `topic-${t.id}`,
        title: t.title,
        excerpt: htmlToText(t.excerpt),
        created_at: t.created_at,
        to: `/t/${t.id}`,
      })),
      more: !!res.topic_list.more_topics_url,
    };
  },

  async memberReplies(username: string, page: number): Promise<{ entries: MemberEntry[]; more: boolean }> {
    const limit = 30;
    const q = new URLSearchParams({
      username,
      filter: "5",
      offset: String(page * limit),
      limit: String(limit),
    });
    const res = await requestJson<{
      user_actions: Array<{
        title: string;
        excerpt: string;
        created_at: string;
        topic_id: number;
        post_number: number;
      }>;
    }>(`/user_actions.json?${q.toString()}`);
    return {
      entries: res.user_actions.map((a) => ({
        key: `reply-${a.topic_id}-${a.post_number}`,
        title: a.title,
        excerpt: htmlToText(a.excerpt),
        created_at: a.created_at,
        to: `/t/${a.topic_id}/${a.post_number}`,
      })),
      more: res.user_actions.length === limit,
    };
  },

  async memberBookmarks(username: string, page: number): Promise<{ entries: MemberEntry[]; more: boolean }> {
    interface Bookmark {
      id: number;
      title: string;
      excerpt?: string;
      created_at: string;
      topic_id?: number;
      linked_post_number?: number;
    }
    const res = await requestJson<{
      bookmarks?: Bookmark[];
      user_bookmark_list?: { bookmarks: Bookmark[]; more_bookmarks_url?: string };
    }>(`/u/${encodeURIComponent(username)}/bookmarks.json?page=${page}`);
    const list = res.user_bookmark_list?.bookmarks ?? res.bookmarks ?? [];
    return {
      entries: list
        .filter((b) => b.topic_id)
        .map((b) => ({
          key: `bookmark-${b.id}`,
          title: b.title,
          excerpt: htmlToText(b.excerpt),
          created_at: b.created_at,
          to: `/t/${b.topic_id}${b.linked_post_number ? `/${b.linked_post_number}` : ""}`,
        })),
      more: !!res.user_bookmark_list?.more_bookmarks_url,
    };
  },

  async topicSettings(id: number): Promise<TopicSettings> {
    return requestJson(`/yamiker/manage/topics/${id}.json`);
  },

  async saveTopicSettings(settings: TopicSettings): Promise<TopicSettings> {
    return sendJson("PUT", `/yamiker/manage/topics/${settings.id}.json`, settings);
  },

  async spaceSettings(): Promise<SpaceSettings[]> {
    return (await requestJson<{ spaces: SpaceSettings[] }>("/yamiker/manage/spaces.json")).spaces;
  },

  async saveSpaceSettings(space: SpaceSettings): Promise<SpaceSettings> {
    return sendJson("PUT", `/yamiker/manage/spaces/${space.id}.json`, {
      enabled: space.enabled,
      group: space.group,
      order: space.order,
    });
  },
};

const LIKE_ACTION = 2;

export function likeState(post: DiscoursePost): {
  count: number;
  acted: boolean;
  canAct: boolean;
  canUndo: boolean;
} {
  const like = post.actions_summary?.find((a) => a.id === LIKE_ACTION);
  return {
    count: like?.count ?? 0,
    acted: !!like?.acted,
    canAct: !!like?.can_act,
    canUndo: !!like?.can_undo,
  };
}

const FLAG_REASONS = [
  { id: 8, label: "垃圾广告", hint: "推广、刷屏或无意义的内容", needsMessage: false },
  { id: 4, label: "不当内容", hint: "攻击、骚扰、歧视或令人不适的内容", needsMessage: false },
  { id: 3, label: "偏离主题", hint: "与当前讨论无关", needsMessage: false },
  { id: 10, label: "违法内容", hint: "请说明涉及的问题", needsMessage: true },
  { id: 7, label: "其他问题", hint: "请告诉管理员需要注意什么", needsMessage: true },
];

/** The reasons for which the current user may report this post. Discourse decides which ones. */
export function flagReasons(post: DiscoursePost) {
  return FLAG_REASONS.filter((r) => post.actions_summary?.some((a) => a.id === r.id && a.can_act));
}

export function htmlToText(html?: string | null): string {
  if (!html) return "";
  return new DOMParser().parseFromString(html, "text/html").body.textContent?.trim() ?? "";
}

export function resolveAvatar(template?: string | null, size = 96): string {
  if (!template) return "";
  return template.replace("{size}", String(size));
}

export function formatRelativeDate(iso: string): string {
  try {
    const d = new Date(iso);
    const diffMs = Date.now() - d.getTime();
    const mins = Math.floor(diffMs / 60000);
    if (mins < 60) return `${Math.max(mins, 1)} 分钟前`;
    const hours = Math.floor(mins / 60);
    if (hours < 24) return `${hours} 小时前`;
    const days = Math.floor(hours / 24);
    if (days < 7) return `${days} 天前`;
    return new Intl.DateTimeFormat("zh-CN", { month: "short", day: "numeric" }).format(d);
  } catch {
    return "";
  }
}
