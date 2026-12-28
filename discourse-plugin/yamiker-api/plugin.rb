# frozen_string_literal: true

# name: yamiker-api
# about: Lightweight structured JSON endpoints for the YamikerSuper Vue 3 frontend shell
# version: 1.1.0
# authors: Yamiker

enabled_site_setting :yamiker_api_enabled

module ::YamikerApi
  PLUGIN_NAME = "yamiker-api"
end

require_relative "lib/yamiker_api/engine"
require_relative "lib/yamiker_api/default_spaces"

after_initialize do
  %w[
    ys_featured_essay
    ys_read_minutes
    ys_wiki_track
    ys_wiki_order
    ys_tool_category
    ys_tool_pricing
    ys_tool_verdict
    ys_tool_url
    ys_tool_pick
  ].each { |f| register_topic_custom_field_type(f, :string) }

  %w[
    ys_space_group
    ys_space_order
  ].each { |f| register_category_custom_field_type(f, :string) }
end
