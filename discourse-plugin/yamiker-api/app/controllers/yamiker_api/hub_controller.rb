# frozen_string_literal: true

module ::YamikerApi
  class HubController < ::ApplicationController
    requires_plugin ::YamikerApi::PLUGIN_NAME

    def bootstrap
      categories = visible_spaces.to_a
      cf_by_cat =
        CategoryCustomField
          .where(category_id: categories.map(&:id))
          .where("name LIKE 'ys_%'")
          .group_by(&:category_id)
          .transform_values { |rows| rows.each_with_object({}) { |r, h| h[r.name] = r.value } }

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

      order_by = params[:sort] == "top" ? "like_count DESC, posts_count DESC" : "created_at DESC"
      topics = scope.order(Arel.sql(order_by)).limit(40).to_a

      cf_map = load_topic_cf(topics)

      items =
        topics.map do |t|
          cf = cf_map[t.id] || {}
          {
            id: t.id,
            title: t.title,
            slug: t.slug,
            excerpt: t.excerpt.presence || "",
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

      featured = items.find { |i| i[:featured] } || items.first

      render json: {
               featured: featured,
               topics: items,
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
              excerpt: t.excerpt.presence || "",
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
              verdict: cf["ys_tool_verdict"] || t.excerpt.to_s,
              external_url: cf["ys_tool_url"] || "",
              is_pick: cf["ys_tool_pick"] == "true",
              author_name: t.user&.name.presence || t.user&.username,
              reply_count: [t.posts_count - 1, 0].max,
              like_count: t.like_count,
              excerpt: t.excerpt.presence || "",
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
      Topic.secured(guardian).listable_topics.visible
    end

    def visible_topics_with_field(name)
      visible_topics.where(id: TopicCustomField.where(name: name).select(:topic_id))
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
