# frozen_string_literal: true

puts "=== Cleaning old temporary demo data & seeding YamikerSuper ==="

# Clean old Superlinear demo sidebar sections & categories
old_sidebar_titles = [
  "公共区 · 市政厅", "公共区 · 广场", "公共区 · 会场",
  "会员区 · 俱乐部", "会员区 · 工作室", "Academy · 课程", "公开 · 实验田"
]
SidebarSection.where(title: old_sidebar_titles, public: true).destroy_all

old_slugs = %w[
  start-here announcements introductions community-support
  knowledge-bank share-projects jobs-collab open-forum watercooler
  events-space event-replays main-community opportunities masterclass-archive
  deep-news toolbox studio-qa course-ai-coding course-ai-builders
  course-ai-architect course-craft course-open-free editorial-lab wishlist
]
Category.where(slug: old_slugs).find_each do |cat|
  Topic.where(category_id: cat.id).find_each { |t| t.destroy! }
  cat.destroy!
end

# 1. Core Site Settings for YamikerSuper
SiteSetting.title = "YamikerSuper"
SiteSetting.site_description = "面向在校大学生与成长型开发者的个人品牌 AI 思维与工具实践社区"
SiteSetting.default_locale = "zh_CN"
SiteSetting.yamiker_api_enabled = true
SiteSetting.min_topic_title_length = 4
SiteSetting.min_post_length = 10

# 2. Seed Curator & Community Members
def ensure_user(username:, name:, email:, admin: false, moderator: false, bio: "")
  user = User.find_by(username: username)
  unless user
    user = User.new(
      username: username,
      name: name,
      email: email,
      password: ENV.fetch("YAMIKER_SEED_PASSWORD") { raise "Please set YAMIKER_SEED_PASSWORD env var before running seed script" },
      active: true,
      approved: true,
      admin: admin,
      moderator: moderator,
      trust_level: TrustLevel[4],
    )
    user.save!(validate: false)
    user.activate
  end
  user.user_profile.update!(bio_raw: bio) if bio.present?
  user
end

yamiker = ensure_user(
  username: "yamiker",
  name: "Yamiker",
  email: "yamiker@yamikersuper.local",
  admin: true,
  moderator: true,
  bio: "YamikerSuper 主理人 · 分享 AI 思维、工具使用实战与现代开发工程实践",
)
zhixia = ensure_user(
  username: "lin_zhixia",
  name: "林知夏",
  email: "zhixia@yamikersuper.local",
  bio: "计算机系大三 · 科研论文工作流与本地检索爱好者",
)
chenyu = ensure_user(
  username: "chen_yu",
  name: "陈屿",
  email: "chenyu@yamikersuper.local",
  bio: "独立开发者 · 热爱现代原生 Web 与开源小工具",
)
zhouming = ensure_user(
  username: "zhou_ming",
  name: "周明",
  email: "zhouming@yamikersuper.local",
  bio: "自动化专业大二 · 正在从零入门 AI 编程与硬件脚本",
)

# 3. Create YamikerSuper Categories (Spaces)
def ensure_space(name:, slug:, color:, description:, group:, order:, user:)
  cat = Category.find_by(slug: slug) || Category.create!(
    name: name,
    slug: slug,
    color: color,
    text_color: "FFFFFF",
    description: description,
    user: user,
  )
  cat.update!(name: name, color: color, description: description)
  cat.custom_fields["ys_space_group"] = group
  cat.custom_fields["ys_space_order"] = order.to_s
  cat.save_custom_fields(true)
  cat
end

spaces = {
  notes: ensure_space(name: "主理人手记", slug: "yamiker-notes", color: "0C3323", description: "Yamiker 个人思考、AI 思维观察与长期主义随笔。", group: "主理人 · 导览", order: 1, user: yamiker),
  start: ensure_space(name: "从这里开始", slug: "ys-start-here", color: "14533B", description: "社区导览、AI 思维学习路线图与提问规范。", group: "主理人 · 导览", order: 2, user: yamiker),
  thinking: ensure_space(name: "AI 思维拆解", slug: "ai-thinking", color: "0E6B49", description: "拆解 AI 时代的认知框架、问题抽象与反幻觉判断力。", group: "广场 · 讨论流", order: 3, user: yamiker),
  workflow: ensure_space(name: "工具实操与工作流", slug: "tools-workflow", color: "15805B", description: "经实战检验的 AI 工具用法、组合工作流与避坑笔记。", group: "广场 · 讨论流", order: 4, user: yamiker),
  showcase: ensure_space(name: "作品展示 Showcase", slug: "ys-showcase", color: "0F766E", description: "展示大学生与开发者从 0 到 1 做出并落地的真实小作品。", group: "广场 · 讨论流", order: 5, user: yamiker),
  qa: ensure_space(name: "提问与排坑 Q&A", slug: "ys-qa", color: "3F6255", description: "工具使用卡点、报错排查、选型困惑的互助问答区。", group: "广场 · 讨论流", order: 6, user: yamiker),
  wiki: ensure_space(name: "结构化知识库", slug: "ys-wiki", color: "0C3323", description: "按阶段归档的常青 AI 思维手册、校园实战与工程指南。", group: "沉淀 · 知识与工具", order: 7, user: yamiker),
  toolbox: ensure_space(name: "AI 工具箱", slug: "ys-toolbox", color: "0E6B49", description: "精选高复利 AI 工具评测与真实成员反馈。", group: "沉淀 · 知识与工具", order: 8, user: yamiker),
}

def seed_topic(user:, category:, title:, raw:, custom_fields: {}, likes: 0)
  existing = Topic.where(category_id: category.id, title: title, deleted_at: nil).first
  topic =
    if existing
      existing
    else
      PostCreator.new(user, title: title, raw: raw, category: category.id, skip_validations: true).create!.topic
    end

  custom_fields.each { |k, v| topic.custom_fields[k.to_s] = v.to_s }
  topic.save_custom_fields(true)
  topic.update_column(:like_count, likes) if likes > 0 && topic.like_count == 0
  topic
end

# 4. Seed Featured Essay & Community Discussions
seed_topic(
  user: yamiker,
  category: spaces[:notes],
  title: "意图的架构：大学生如何把 AI 从代写工具变成思考杠杆",
  raw: <<~MD,
    很多同学第一次接触大模型，最容易陷入两个极端：要么把它当成「帮我写作业/写论文」的快捷代写机，要么每天刷着几百条“震撼发布”而越学越焦虑。

    在 **YamikerSuper** 社区里，我们反复强调一个核心观念——**AI 时代最稀缺的不是答案，而是清晰的意图（Intention）与判断标准**。

    ### 建立 AI 思维的三个底层动作

    1. **先拆问题，再开对话**：在敲下第一句 Prompt 之前，用 3 分钟写清「背景、目标、约束条件、验收标准」。模型输出的质量上限，取决于你对问题的清晰度。
    2. **把 AI 当成反方辩手，而不是迎合者**：主动要求它指出你方案的薄弱环节、反例与边界情况，逼出真实盲点。
    3. **每一次好对话都要沉淀成资产**：把验证过的思路整理进个人笔记或社区知识库，而不是让有价值的思考沉没在聊天记录里。

    欢迎在下方评论区分享：你最近一次用 AI 真正提升自己思考深度的真实案例是什么？
  MD
  custom_fields: { ys_featured_essay: "true", ys_read_minutes: "12" },
  likes: 128,
)

seed_topic(
  user: zhixia,
  category: spaces[:workflow],
  title: "期末论文文献精读工作流：Zotero + 本地检索 + 零幻觉对比矩阵",
  raw: <<~MD,
    上学期写课程综述踩过一次大坑——直接问通用聊天机器人某篇顶会论文的实验数据，它一本正经编了三个不存在的指标。后来我迭代出一套**零幻觉文献精读工作流**，实测 2 小时可以高质量啃完 15 篇英文论文：

    - **Step 1：统一归档**：所有 PDF 先入 Zotero，按研究子问题打标签。
    - **Step 2：限定信源问答**：导入 NotebookLM，只基于原文提问并逐条点击角标回溯原文段落。
    - **Step 3：强迫自己手写对比矩阵**：列出「核心假设 / 方法差异 / 局限性 / 对我课题的启发」四列，只让 AI 帮我查漏补缺，绝不直接照搬整段生成文本。

    如果大家有更好的科研或课程复习工作流，欢迎一起补充！
  MD
  custom_fields: { ys_read_minutes: "8" },
  likes: 94,
)

seed_topic(
  user: chenyu,
  category: spaces[:showcase],
  title: "周末 12 小时开源了个教务课表解析小工具，一键导入手机日历",
  raw: <<~MD,
    每次新学期都要手动把教务系统里密密麻麻的课表抄进手机日历，太折磨人了。受社区「从身边最小痛点做出第一个真实作品」的启发，我用周末 12 小时做了个纯浏览器端运行的课表转 `.ics` 小工具：

    - 全程本地解析，**不上传任何教务账号或个人数据**；
    - 前端严格按 Modern Web Guidance 编写，用原生 `<dialog>` 做预览弹窗，打包后不到 18KB；
    - 目前已经在我们学院群内测，帮 300 多位同学省下了手动录入时间。

    很想听听社区里在校同学和社会开发者们对交互与容错处理的改进建议！
  MD
  custom_fields: { ys_read_minutes: "6" },
  likes: 76,
)

seed_topic(
  user: yamiker,
  category: spaces[:thinking],
  title: "从「问 AI 一个答案」到「给 AI 设计一套验收标准」",
  raw: <<~MD,
    很多准备找实习的同学问我：为什么同样用 AI 写代码、写简历、做方案，有人交出来的东西一眼“AI 味”，有人却能做出接近资深工程师水准的交付？

    核心分水岭在于**你是否掌握“验收标准设计”**。当你只说“帮我写个个人网站”，AI 只能给你平均值；当你给出清晰的视觉参考、信息层级、边界条件与代码规范，AI 才能成为真正的高效协作者。
  MD
  custom_fields: { ys_read_minutes: "9" },
  likes: 112,
)

seed_topic(
  user: zhouming,
  category: spaces[:qa],
  title: "大二新手用 AI 辅助写代码，一离开补全就调不动 Bug 怎么办？",
  raw: <<~MD,
    最近用 AI 辅助写完两个课程实验和前端小项目，成就感挺强，但前几天上机闭卷调试时发现一遇到报错就有点慌。

    想请教 Yamiker 和社区里的开发者前辈：大学阶段应该怎么分配「手写基础」和「AI 提效」的比例？
  MD
  custom_fields: { ys_read_minutes: "4" },
  likes: 51,
)

seed_topic(
  user: yamiker,
  category: spaces[:start],
  title: "欢迎来到 YamikerSuper：社区导览、AI 学习路径与提问建议",
  raw: <<~MD,
    你好，欢迎来到 **YamikerSuper**！

    这是一个围绕「**AI 思维建立 + 工具实战经验 + 真实作品沉淀**」打造的个人品牌社区。无论你是刚接触 AI 的大一大二同学，还是已经在做项目的独立开发者，都可以按以下路径快速融入：

    1. 先去 **结构化知识库** 读完前两篇 AI 思维入门指南；
    2. 去 **AI 工具箱** 挑 1–2 款最贴合你当下场景（论文/编程/效率）的工具跑通一次真实任务；
    3. 把你的过程、踩坑或小作品发到 **讨论广场**，这里鼓励克制、真诚、有复利的交流。
  MD
  custom_fields: { ys_read_minutes: "5" },
  likes: 88,
)

# 5. Seed Structured Wiki Guides
wiki_defs = [
  {
    track: "mindset", order: 1, min: 8, likes: 142,
    title: "第一性原理式提问：把模糊想法拆成可执行规格",
    raw: "脱离玄学提示词模板，用「背景 / 目标 / 约束 / 验收」四段式结构清晰表达意图。\n\n### 为什么模板会迅速过时？\n模型能力每季度都在变化，但**把复杂问题结构化表达**的能力永远不会过时。本篇手册带你通过 4 个校园与开发真实案例掌握结构化提问。",
  },
  {
    track: "mindset", order: 2, min: 6, likes: 98,
    title: "抗幻觉验证清单：写论文与查 API 必做的 3 步核查",
    raw: "大模型最危险的地方不是“不会”，而是“用极度自信的语气编造细节”。\n\n本手册整理了科研引用核验、官方文档交叉验证、以及用最小可运行测试验证代码逻辑的 3 步防呆清单。",
  },
  {
    track: "study", order: 3, min: 12, likes: 115,
    title: "英文论文精读与个人知识内化手册（大学生实战版）",
    raw: "从摘要预筛、方法拆解、图表精读到建立个人文献对比矩阵，教你把读过的每篇论文真正转化为自己的思考积木，而不是停留在收藏夹吃灰。",
  },
  {
    track: "study", order: 4, min: 10, likes: 89,
    title: "把课程大作业升级为拿得出手的开源作品集",
    raw: "如何选一个真实的小痛点、写一份清晰的 README、录一段 30 秒演示 GIF，让你的项目在实习面试和社区 Showcase 中脱颖而出。",
  },
  {
    track: "dev", order: 5, min: 15, likes: 134,
    title: "AI Coding 协作心法：先定架构与 Web 规范，再让 AI 动手",
    raw: "面向进阶同学与社会开发者：为什么让 AI 自由发挥容易产出臃肿代码？演示如何结合 Google Chrome Modern Web Guidance、明确接口契约与视觉原型，把 AI 变成可靠的工程搭档。",
  },
  {
    track: "dev", order: 6, min: 11, likes: 77,
    title: "从本地 Demo 到上线访问：个人站点与开源社区部署指南",
    raw: "梳理域名解析、反向代理、HTTPS、环境变量管理与备份策略，帮你稳稳跨过“本地能跑但不敢上线”的最后一公里。",
  },
]

wiki_defs.each do |w|
  seed_topic(
    user: yamiker,
    category: spaces[:wiki],
    title: w[:title],
    raw: w[:raw],
    custom_fields: { ys_wiki_track: w[:track], ys_wiki_order: w[:order], ys_read_minutes: w[:min] },
    likes: w[:likes],
  )
end

# 6. Seed AI Toolbox Curated Reviews
tool_defs = [
  {
    cat: "coding", pricing: "免费起步 / 订阅", pick: "true", likes: 118,
    url: "https://antigravity.google",
    name: "Antigravity / AI Coding IDE",
    verdict: "把架构思考、视觉审美与代码审查握在自己手里，把重复实现交给智能体协作完成。",
    raw: "### 为什么推荐给大学生与开发者？\n\n比起零散复制代码片段，现代 Agentic IDE 能理解整个仓库上下文、执行终端验证并配合规范文档稳定输出。\n\n**Yamiker 使用建议**：永远先明确需求方案与设计稿，再分步实施并做浏览器实测验收。",
  },
  {
    cat: "research", pricing: "免费可用", pick: "false", likes: 96,
    url: "https://notebooklm.google.com",
    name: "NotebookLM",
    verdict: "严格限定在你上传的教材、讲义和 PDF 论文内问答并附精确出处，期末复习与文献综述神器。",
    raw: "### 核心亮点\n\n- 严格溯源到你上传的原始 PDF 页码与段落，极大降低幻觉风险；\n- 非常适合考前整理知识脉络、对比多篇英文顶会论文的方法差异。",
  },
  {
    cat: "coding", pricing: "开源免费", pick: "false", likes: 84,
    url: "https://github.com/GoogleChrome/modern-web-guidance",
    name: "Modern Web Guidance",
    verdict: "Google Chrome 团队联合推出的现代 Web 开发规范库，让 AI 优先使用原生高性能浏览器能力。",
    raw: "### 为什么前端同学一定要装？\n\n直接把原生 `<dialog>`、Popover API、Container Queries、Subgrid、`light-dark()` 与无障碍规范注入开发流程，彻底告别过时的前端补丁与重型第三方依赖。",
  },
  {
    cat: "research", pricing: "开源免费", pick: "false", likes: 73,
    url: "https://www.zotero.org",
    name: "Zotero 个人文献库",
    verdict: "开源跨平台文献管理基石，配合结构化笔记沉淀可伴随整个大学与科研阶段的数字花园。",
    raw: "### 实战搭配建议\n\n用 Zotero 管理原始文献和标签，搭配 Markdown 笔记工具输出你自己的方法对比矩阵，形成长期可检索的个人知识资产。",
  },
  {
    cat: "efficiency", pricing: "开源免费", pick: "false", likes: 68,
    url: "https://excalidraw.com",
    name: "Excalidraw + Mermaid",
    verdict: "用极简手绘风格快速把抽象 AI 思维与系统架构可视化，课程汇报、论文配图与技术博客必备。",
    raw: "### 提效工作流\n\n先用纯文本写清模块关系生成 Mermaid 图，再导入 Excalidraw 微调配色与布局，10 分钟即可产出清晰专业的架构图。",
  },
  {
    cat: "efficiency", pricing: "开源免费", pick: "false", likes: 61,
    url: "https://github.com/discourse/discourse",
    name: "Discourse 开源社区引擎",
    verdict: "成熟可靠的开源讨论底座，支持作为无头后端为个人品牌独立前端提供账号、搜索、发帖与权限体系。",
    raw: "### 架构实践\n\n我们当前所在的 **YamikerSuper** 社区正是采用「Discourse 后端 + Vue 3 / Tailwind CSS v4 独立前端壳层」的混合架构，兼顾极致视觉自由度与企业级社区稳定性。",
  },
]

tool_defs.each do |t|
  seed_topic(
    user: yamiker,
    category: spaces[:toolbox],
    title: t[:name],
    raw: t[:raw],
    custom_fields: {
      ys_tool_category: t[:cat],
      ys_tool_pricing: t[:pricing],
      ys_tool_verdict: t[:verdict],
      ys_tool_url: t[:url],
      ys_tool_pick: t[:pick],
      ys_read_minutes: "4",
    },
    likes: t[:likes],
  )
end

puts "=== YamikerSuper Seed Completed Successfully ==="
