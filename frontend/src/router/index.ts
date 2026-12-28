import { createRouter, createWebHistory } from "vue-router";
import HomeView from "../views/HomeView.vue";
import CommunityView from "../views/CommunityView.vue";
import TopicDetailView from "../views/TopicDetailView.vue";
import WikiView from "../views/WikiView.vue";
import ToolboxView from "../views/ToolboxView.vue";
import AboutView from "../views/AboutView.vue";

export const router = createRouter({
  history: createWebHistory(),
  scrollBehavior(to, from, saved) {
    // Switching tabs on a page changes only the query and must not jump to the top.
    if (to.path === from.path) return false;
    return saved ?? { top: 0 };
  },
  routes: [
    { path: "/", name: "home", component: HomeView, meta: { title: "YamikerSuper — AI 思维与工具实践社区" } },
    { path: "/community", name: "community", component: CommunityView, meta: { title: "讨论广场 | YamikerSuper" } },
    { path: "/community/:space", name: "community-space", component: CommunityView, meta: { title: "讨论广场 | YamikerSuper" } },
    // Discourse links come as /t/12, /t/12/3 (reply 3), /t/slug/12 and /t/slug/12/3.
    {
      path: "/t/:id(\\d+)/:post(\\d+)?",
      alias: "/t/:slug/:id(\\d+)/:post(\\d+)?",
      name: "topic",
      component: TopicDetailView,
      meta: { title: "讨论详情 | YamikerSuper" },
    },
    {
      path: "/members/:username",
      name: "member",
      component: () => import("../views/MemberView.vue"),
      meta: { title: "成员 | YamikerSuper" },
    },
    {
      path: "/inbox",
      name: "inbox",
      component: () => import("../views/InboxView.vue"),
      meta: { title: "通知 | YamikerSuper" },
    },
    {
      path: "/manage/spaces",
      name: "manage-spaces",
      component: () => import("../views/ManageSpacesView.vue"),
      meta: { title: "管理空间 | YamikerSuper" },
    },
    { path: "/wiki", name: "wiki", component: WikiView, meta: { title: "结构化知识库 | YamikerSuper" } },
    { path: "/toolbox", name: "toolbox", component: ToolboxView, meta: { title: "AI 工具箱 | YamikerSuper" } },
    { path: "/about", name: "about", component: AboutView, meta: { title: "关于 Yamiker | YamikerSuper" } },
    { path: "/:pathMatch(.*)*", redirect: "/" },
  ],
});

router.afterEach((to) => {
  if (typeof document !== "undefined" && typeof to.meta.title === "string") {
    document.title = to.meta.title;
  }
});
