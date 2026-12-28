# frozen_string_literal: true

module ::YamikerApi
  # Lets admins maintain the wiki, the toolbox, featured essays and spaces from the frontend.
  class ManageController < ::ApplicationController
    requires_plugin ::YamikerApi::PLUGIN_NAME
    requires_login
    before_action :ensure_admin

    WIKI_TRACKS = %w[mindset study dev].freeze
    TOOL_CATEGORIES = %w[coding research efficiency].freeze
    TOPIC_FIELDS = %w[
      ys_featured_essay
      ys_read_minutes
      ys_wiki_track
      ys_wiki_order
      ys_tool_category
      ys_tool_pricing
      ys_tool_verdict
      ys_tool_url
      ys_tool_pick
    ].freeze

    def show_topic
      render json: topic_settings(find_topic)
    end

    def update_topic
      topic = find_topic
      values = {
        "ys_featured_essay" => boolean(params[:featured]) ? "true" : nil,
        "ys_read_minutes" => integer(:read_minutes, params[:read_minutes], 1..600),
        **wiki_fields,
        **tool_fields,
      }

      write_fields(topic, values)
      log("yamiker_topic_settings", { topic_id: topic.id }.merge(values.compact))
      render json: topic_settings(topic)
    end

    def spaces
      categories = Category.order(:position, :id).to_a
      Category.preload_custom_fields(categories, %w[ys_space_group ys_space_order])
      render json: { spaces: categories.map { |c| space_settings(c) } }
    end

    def update_space
      category = Category.find_by(id: params[:id])
      raise Discourse::NotFound if category.nil?

      values =
        if boolean(params[:enabled])
          {
            "ys_space_group" => text(:group, params[:group], 40, required: true),
            "ys_space_order" => integer(:order, params[:order], 0..9999) || "0",
          }
        else
          { "ys_space_group" => nil, "ys_space_order" => nil }
        end

      write_fields(category, values)
      log("yamiker_space_settings", { category: category }.merge(values.compact))
      render json: space_settings(category)
    end

    private

    def find_topic
      topic = Topic.listable_topics.find_by(id: params[:id])
      raise Discourse::NotFound if topic.nil? || Category.exists?(topic_id: topic.id)
      topic
    end

    def wiki_fields
      wiki = params[:wiki].presence
      return { "ys_wiki_track" => nil, "ys_wiki_order" => nil } if wiki.nil?

      {
        "ys_wiki_track" => one_of(:track, wiki[:track], WIKI_TRACKS),
        "ys_wiki_order" => integer(:order, wiki[:order], 0..9999) || "0",
      }
    end

    def tool_fields
      tool = params[:tool].presence
      if tool.nil?
        return(
          {
            "ys_tool_category" => nil,
            "ys_tool_pricing" => nil,
            "ys_tool_verdict" => nil,
            "ys_tool_url" => nil,
            "ys_tool_pick" => nil,
          }
        )
      end

      {
        "ys_tool_category" => one_of(:category, tool[:category], TOOL_CATEGORIES),
        "ys_tool_pricing" => text(:pricing, tool[:pricing], 40),
        "ys_tool_verdict" => text(:verdict, tool[:verdict], 300),
        "ys_tool_url" => web_url(:url, tool[:url]),
        "ys_tool_pick" => boolean(tool[:pick]) ? "true" : nil,
      }
    end

    def topic_settings(topic)
      cf = topic.custom_fields
      {
        id: topic.id,
        featured: cf["ys_featured_essay"] == "true",
        read_minutes: cf["ys_read_minutes"]&.to_i,
        wiki:
          cf["ys_wiki_track"].presence &&
            { track: cf["ys_wiki_track"], order: cf["ys_wiki_order"].to_i },
        tool:
          cf["ys_tool_category"].presence &&
            {
              category: cf["ys_tool_category"],
              pricing: cf["ys_tool_pricing"].to_s,
              verdict: cf["ys_tool_verdict"].to_s,
              url: cf["ys_tool_url"].to_s,
              pick: cf["ys_tool_pick"] == "true",
            },
      }
    end

    def space_settings(category)
      group = category.custom_fields["ys_space_group"]
      {
        id: category.id,
        name: category.name,
        slug: category.slug,
        restricted: category.read_restricted,
        enabled: group.present?,
        group: group.to_s,
        order: category.custom_fields["ys_space_order"].to_i,
      }
    end

    # A nil value removes the field: the list endpoints only check that a field exists.
    def write_fields(record, values)
      values.each do |name, value|
        value.nil? ? record.custom_fields.delete(name) : record.custom_fields[name] = value
      end
      record.save_custom_fields(true)
    end

    def boolean(value)
      ActiveModel::Type::Boolean.new.cast(value) || false
    end

    def integer(name, value, range)
      return if value.blank?
      number = Integer(value.to_s, 10, exception: false)
      raise Discourse::InvalidParameters.new(name) if number.nil? || range.exclude?(number)
      number.to_s
    end

    def text(name, value, max, required: false)
      value = value.to_s.strip
      raise Discourse::InvalidParameters.new(name) if value.length > max
      raise Discourse::InvalidParameters.new(name) if required && value.empty?
      value.presence
    end

    def one_of(name, value, allowed)
      raise Discourse::InvalidParameters.new(name) if allowed.exclude?(value)
      value
    end

    # The frontend uses this value as a link target, so only web addresses are accepted.
    def web_url(name, value)
      value = text(name, value, 500)
      return if value.nil?
      uri = URI.parse(value)
      raise Discourse::InvalidParameters.new(name) if !uri.is_a?(URI::HTTP) || uri.host.blank?
      value
    rescue URI::InvalidURIError
      raise Discourse::InvalidParameters.new(name)
    end

    def log(type, details)
      StaffActionLogger.new(current_user).log_custom(type, details)
    end
  end
end
