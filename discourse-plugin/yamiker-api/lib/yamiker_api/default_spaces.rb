# frozen_string_literal: true

module ::YamikerApi
  # Creates the default spaces on a new site. A category whose slug already exists is left as it is.
  module DefaultSpaces
    GUIDE = "主理人 · 导览"
    FORUM = "广场 · 讨论流"
    LIBRARY = "沉淀 · 知识与工具"

    # In a staff_only space only staff can start topics. Every member can reply.
    SPACES = [
      { slug: "yamiker-notes", name: "主理人手记", color: "0C3323", group: GUIDE, staff_only: true, description: "Yamiker 个人思考、AI 思维观察与长期主义随笔。" },
      { slug: "ys-start-here", name: "从这里开始", color: "14533B", group: GUIDE, staff_only: true, description: "社区导览、AI 思维学习路线图与提问规范。" },
      { slug: "ai-thinking", name: "AI 思维拆解", color: "0E6B49", group: FORUM, description: "拆解 AI 时代的认知框架、问题抽象与反幻觉判断力。" },
      { slug: "tools-workflow", name: "工具实操与工作流", color: "15805B", group: FORUM, description: "经实战检验的 AI 工具用法、组合工作流与避坑笔记。" },
      { slug: "ys-showcase", name: "作品展示 Showcase", color: "0F766E", group: FORUM, description: "展示大学生与开发者从 0 到 1 做出并落地的真实小作品。" },
      { slug: "ys-qa", name: "提问与排坑 Q&A", color: "3F6255", group: FORUM, description: "工具使用卡点、报错排查、选型困惑的互助问答区。" },
      { slug: "ys-wiki", name: "结构化知识库", color: "0C3323", group: LIBRARY, staff_only: true, description: "按阶段归档的常青 AI 思维手册、校园实战与工程指南。" },
      { slug: "ys-toolbox", name: "AI 工具箱", color: "0E6B49", group: LIBRARY, staff_only: true, description: "精选高复利 AI 工具评测与真实成员反馈。" },
    ].freeze

    # Returns [created slugs, skipped slugs].
    def self.create_missing
      SPACES
        .each_with_index
        .partition { |space, index| create(space, index + 1) }
        .map { |entries| entries.map { |space, _| space[:slug] } }
    end

    def self.create(space, order)
      return false if Category.exists?(slug: space[:slug])

      Category.transaction do
        category =
          Category.new(
            name: space[:name],
            slug: space[:slug],
            color: space[:color],
            text_color: "FFFFFF",
            description: space[:description],
            user: Discourse.system_user,
          )
        category.set_permissions(staff: :full, everyone: :create_post) if space[:staff_only]
        category.custom_fields["ys_space_group"] = space[:group]
        category.custom_fields["ys_space_order"] = order.to_s
        category.save!
      end
      true
    end
  end
end
