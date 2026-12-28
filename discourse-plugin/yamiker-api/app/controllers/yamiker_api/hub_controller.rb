# frozen_string_literal: true

module ::YamikerApi
  class HubController < ::ApplicationController
    requires_plugin ::YamikerApi::PLUGIN_NAME

    PAGE_SIZE = 40

    def bootstrap
      categories = visible_spaces.to_a
      cf_by_cat =
        CategoryCustomField
          .where(category_id: categories.map(&:id))
          .where("name LIKE 'ys_%'")
          .group_by(&:category_id)
          .transform_values { |rows| rows.each_with_object({}) { |r, h| h[r.name] = r.value } }

      creatable_ids =
        guardian.can_create_topic?(nil) ? Category.topic_create_allowed(guardian).pluck(:id) : []

      spaces =
        categories
          .map do |cat|
            cf = cf_by_cat[cat.id] || {}
            {
              id: cat.id,
              name: cat.name,
              slug: cat.slug,
              description: cat.description_text.presence || cat.description,
              topic_count: cat.topic_count,
              group: cf["ys_space_group"] || "讨论广场",
              order: cf["ys_space_order"].to_i,
              can_create_topic: creatable_ids.include?(cat.id),
            }
          end
          .sort_by { |s| [s[:order], s[:id]] }

      wiki_count = visible_topics_with_field("ys_wiki_track").count
      tool_count = visible_topics_with_field("ys_tool_category").count
      discussion_count = visible_topics.where(category_id: categories.map(&:id)).count

      render json: {
               site_title: SiteSetting.title,
               csrf_token: form_authenticity_token,
               current_user:
                 current_user && {
                   id: current_user.id,
                   username: current_user.username,
                   name: current_user.name.presence || current_user.username,
                   admin: current_user.admin?,
                   avatar: current_user.avatar_template_url.gsub("{size}", "96"),
                 },
               spaces: spaces,
               stats: {
                 discussions: discussion_count,
                 wiki: wiki_count,
                 tools: tool_count,
               },
             }
    end

    def feed
      spaces = visible_spaces
      if params[:space].present? && params[:space] != "all"
        spaces = spaces.where(slug: params[:space].to_s)
      end
      scope = visible_topics.where(category_id: spaces.pluck(:id)).includes(:user, :category)

      page = params[:page].to_i.clamp(0, 10_000)
      order_by =
        (
          if params[:sort] == "top"
            "topics.like_count DESC, topics.posts_count DESC, topics.id DESC"
          else
            "topics.created_at DESC, topics.id DESC"
          end
        )
      topics = scope.order(Arel.sql(order_by)).offset(page * PAGE_SIZE).limit(PAGE_SIZE).to_a
      total = scope.count

      # Only an essay that was marked as featured may appear as the curator's pick.
      featured =
        scope
          .where(
            id:
              TopicCustomField.where(name: "ys_featured_essay", value: "true").select(:topic_id),
          )
          .order(created_at: :desc)
          .first

      cf_map = load_topic_cf([*topics, featured].compact)

      render json: {
               featured: featured && serialize_feed_topic(featured, cf_map),
               topics: topics.map { |t| serialize_feed_topic(t, cf_map) },
               total: total,
               has_more: (page + 1) * PAGE_SIZE < total,
             }
    end

    def wiki
      topics = visible_topics_with_field("ys_wiki_track").includes(:user, :category).to_a
      cf_map = load_topic_cf(topics)

      guides =
        topics
          .map do |t|
            cf = cf_map[t.id] || {}
            {
              id: t.id,
              title: t.title,
              slug: t.slug,
              excerpt: plain_excerpt(t),
              track: cf["ys_wiki_track"] || "mindset",
              order: cf["ys_wiki_order"].to_i,
              read_minutes: (cf["ys_read_minutes"].presence || "8").to_i,
              author_name: t.user&.name.presence || t.user&.username,
              reply_count: [t.posts_count - 1, 0].max,
              like_count: t.like_count,
              updated_at: t.updated_at.iso8601,
            }
          end
          .sort_by { |g| [g[:order], g[:id]] }

      render json: { guides: guides }
    end

    def toolbox
      topics = visible_topics_with_field("ys_tool_category").includes(:user, :category).to_a
      cf_map = load_topic_cf(topics)

      tools =
        topics
          .map do |t|
            cf = cf_map[t.id] || {}
            {
              id: t.id,
              name: t.title,
              slug: t.slug,
              category: cf["ys_tool_category"] || "coding",
              pricing: cf["ys_tool_pricing"] || "免费起步",
              verdict: cf["ys_tool_verdict"] || plain_excerpt(t),
              external_url: cf["ys_tool_url"] || "",
              is_pick: cf["ys_tool_pick"] == "true",
              author_name: t.user&.name.presence || t.user&.username,
              reply_count: [t.posts_count - 1, 0].max,
              like_count: t.like_count,
              excerpt: plain_excerpt(t),
            }
          end
          .sort_by { |x| [x[:is_pick] ? 0 : 1, x[:id]] }

      render json: { tools: tools }
    end

    private

    # Every query in this controller must start from these scopes. `secured` limits
    # results to the categories that the current user (or an anonymous visitor) may see.
    def visible_spaces
      Category.secured(guardian).where(
        id: CategoryCustomField.where(name: "ys_space_group").select(:category_id),
      )
    end

    def visible_topics
      # Discourse creates an "About the ... category" topic for each category. Those are not posts.
      Topic
        .secured(guardian)
        .listable_topics
        .visible
        .where.not(id: Category.where.not(topic_id: nil).select(:topic_id))
    end

    def visible_topics_with_field(name)
      visible_topics.where(id: TopicCustomField.where(name: name).select(:topic_id))
    end

    def serialize_feed_topic(t, cf_map)
      cf = cf_map[t.id] || {}
      {
        id: t.id,
        title: t.title,
        slug: t.slug,
        excerpt: plain_excerpt(t),
        category_id: t.category_id,
        category_name: t.category&.name,
        category_slug: t.category&.slug,
        author_username: t.user&.username,
        author_name: t.user&.name.presence || t.user&.username,
        author_avatar: t.user ? t.user.avatar_template_url.gsub("{size}", "96") : nil,
        posts_count: t.posts_count,
        reply_count: [t.posts_count - 1, 0].max,
        like_count: t.like_count,
        views: t.views,
        created_at: t.created_at.iso8601,
        bumped_at: t.bumped_at.iso8601,
        featured: cf["ys_featured_essay"] == "true",
        read_minutes: (cf["ys_read_minutes"].presence || "5").to_i,
        is_wiki: cf["ys_wiki_track"].present?,
        is_tool: cf["ys_tool_category"].present?,
      }
    end

    # Topic excerpts are stored as HTML. The frontend shows them as plain text.
    def plain_excerpt(topic)
      Nokogiri::HTML5.fragment(topic.excerpt.to_s).text.strip
    end

    def load_topic_cf(topics)
      TopicCustomField
        .where(topic_id: topics.map(&:id))
        .where("name LIKE 'ys_%'")
        .group_by(&:topic_id)
        .transform_values { |rows| rows.each_with_object({}) { |r, h| h[r.name] = r.value } }
    end
  end
end
