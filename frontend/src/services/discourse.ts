export interface SpaceItem {
  id: number;
  name: string;
  slug: string;
  description: string;
  topic_count: number;
  group: string;
  order: number;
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
  actions_summary?: Array<{ id: number; count?: number; acted?: boolean; can_act?: boolean }>;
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
  post_stream: {
    posts: DiscoursePost[];
  };
}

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

async function requestJson<T>(url: string, init?: RequestInit): Promise<T> {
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
    let msg = `请求失败 (${res.status})`;
    try {
      const errData = (await res.json()) as { error?: string; errors?: string[] };
      if (errData.error) msg = errData.error;
      else if (errData.errors?.length) msg = errData.errors.join("；");
    } catch {
      // ignore non-json errors
    }
    throw new Error(msg);
  }

  return (await res.json()) as T;
}

export const discourseApi = {
  async bootstrap(): Promise<BootstrapResponse> {
    const data = await requestJson<BootstrapResponse>("/yamiker/bootstrap.json");
    setCsrfToken(data.csrf_token);
    return data;
  },

  async feed(space = "all", sort: "latest" | "top" = "latest"): Promise<{ featured: TopicSummary | null; topics: TopicSummary[] }> {
    const q = new URLSearchParams({ space, sort });
    return requestJson(`/yamiker/feed.json?${q.toString()}`);
  },

  async wiki(): Promise<{ guides: WikiGuide[] }> {
    return requestJson("/yamiker/wiki.json");
  },

  async toolbox(): Promise<{ tools: ToolboxItem[] }> {
    return requestJson("/yamiker/toolbox.json");
  },

  async topic(id: number | string): Promise<TopicDetailResponse> {
    return requestJson(`/t/${id}.json`);
  },

  async search(term: string): Promise<SearchResponse> {
    const q = new URLSearchParams({ q: term });
    return requestJson(`/search.json?${q.toString()}`);
  },

  async login(login: string, password: string): Promise<{ user?: { username: string; name: string }; error?: string }> {
    const body = new URLSearchParams({ login, password });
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

  async createTopic(payload: { title: string; raw: string; category: number }): Promise<{ topic_id: number }> {
    return requestJson("/posts.json", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });
  },

  async createReply(payload: { topic_id: number; raw: string }): Promise<DiscoursePost> {
    return requestJson("/posts.json", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });
  },

  async likePost(postId: number): Promise<void> {
    await requestJson("/post_actions.json", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ id: postId, post_action_type_id: 2 }),
    });
  },
};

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
