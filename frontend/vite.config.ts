import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import tailwindcss from "@tailwindcss/vite";

const DISCOURSE_TARGET = "http://localhost:3000";

const proxyPaths = [
  "/yamiker",
  "/session",
  "/posts",
  "/post_actions",
  "/search",
  "/categories.json",
  "/latest.json",
  "/top.json",
  "/topics/",
  "/notifications",
  "/bookmarks",
  "/user_actions.json",
  "/u/",
  "/srv/pv",
  "/letter_avatar",
  "/letter_avatar_proxy",
  "/user_avatar",
  "/uploads",
  "/images/emoji",
];

const proxyConfig: Record<string, { target: string; changeOrigin: boolean }> = {};
for (const path of proxyPaths) {
  proxyConfig[path] = { target: DISCOURSE_TARGET, changeOrigin: true };
}
// Proxy Discourse JSON endpoints for topics: /t/*.json -> Discourse
proxyConfig["^/t/.*\\.json"] = { target: DISCOURSE_TARGET, changeOrigin: true };

export default defineConfig({
  plugins: [vue(), tailwindcss()],
  build: {
    // Discourse already uses /assets on the same domain.
    assetsDir: "ys-assets",
  },
  server: {
    port: 5173,
    proxy: proxyConfig,
  },
});
