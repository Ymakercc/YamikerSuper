# YamikerSuper

面向在校大学生与成长型开发者的个人品牌 AI 思维与工具实践社区。

采用 **Discourse 开源后端引擎 + 独立 Vue 3 / TypeScript / Tailwind CSS v4 现代 Web 前端壳层** 混合架构，前端严格遵循 Google Chrome [Modern Web Guidance](https://github.com/GoogleChrome/modern-web-guidance) 规范编写。

## 仓库结构

```text
YamikerSuper/
├── frontend/                           # Vue 3 + TypeScript + Tailwind CSS v4 + Vite 独立前端壳层
│   └── src/
│       ├── assets/                     # 主视觉图片与自带的英文字体
│       ├── config/brand.ts             # 品牌名称、主理人文案与导航集中配置
│       ├── config/library.ts           # 知识库栏目与工具箱分类
│       ├── styles/main.css             # Tailwind v4 + light-dark() / oklab / 原生 <dialog> 设计系统
│       ├── services/discourse.ts       # Discourse REST API & CSRF 会话客户端
│       ├── composables/                # 登录状态、草稿、通知、阅读上报
│       ├── components/                 # 顶部导航、编辑器与原生 <dialog>（登录、发帖、举报、内容设置、全站检索）
│       └── views/                      # 精选主页、讨论广场、帖子详情、知识库、AI 工具箱、关于页、通知、成员主页、管理空间
├── deploy/                             # 正式环境的 Nginx 配置
├── docs/deploy.md                      # 正式环境部署、备份与升级
└── discourse-plugin/
    ├── yamiker-api/                    # 极简 Discourse JSON 接口插件（/yamiker/*）
    └── seed_yamikersuper.rb            # 本地开发数据初始化脚本
```

## 本地运行指南

### 1. 启动 Discourse 后端（端口 `3000`）
1. 将 `discourse-plugin/yamiker-api` 复制到你的 Discourse 仓库 `plugins/` 目录下。
2. 初始化本地测试空间与种子数据（通过环境变量指定密码）：
   ```bash
   YAMIKER_SEED_PASSWORD="your-local-dev-password" bin/rails runner path/to/seed_yamikersuper.rb
   ```
   > 该脚本只用于本地开发：它会创建演示管理员、虚构成员和点赞数，并改写站点设置。在正式环境（`RAILS_ENV=production`）中会直接退出，不做任何改动。
3. 启动 Discourse 开发服务：
   ```bash
   bin/dev --only rails
   ```
   注册、找回密码、用户主页和后台使用 Discourse 自带页面。需要测试这些页面时，请运行完整的 `bin/dev`。

### 2. 启动 Vue 3 前端壳层（端口 `5173`）
```bash
cd frontend
npm install
npm run dev
```
访问 `http://localhost:5173/`（Vite 开发代理会自动将 API、登录会话与头像请求透传至 `http://localhost:3000`）。

## 管理内容

用管理员账号登录前端后：

- 打开任意帖子，点“内容设置”，可以把它设为首页精选、收进知识库或收进 AI 工具箱。
- 右上角头像菜单里的“管理空间”决定哪些分类显示在讨论广场，以及分组和顺序。
- 成员的举报进入 Discourse 审核队列，从头像菜单的“审核举报”打开。

帖子和回复的草稿只保存在当前浏览器里，退出登录时清除。

## 部署

前端和 Discourse 使用同一个域名，由 Nginx 分流。步骤见 [docs/deploy.md](docs/deploy.md)。

## 测试

插件测试需要 Discourse 测试环境，在 Discourse 仓库中运行：

```bash
LOAD_PLUGINS=1 bin/rspec plugins/yamiker-api/spec
```

## License

GPL-2.0（与 Discourse 上游保持兼容）
