# frozen_string_literal: true

module ::YamikerApi
  # Renders a draft exactly as Discourse will render the post.
  class PreviewController < ::ApplicationController
    requires_plugin ::YamikerApi::PLUGIN_NAME
    requires_login

    def create
      RateLimiter.new(current_user, "yamiker_preview", 30, 1.minute).performed!

      raw = params.require(:raw).to_s
      raise Discourse::InvalidParameters.new(:raw) if raw.length > SiteSetting.max_post_length

      render json: { cooked: PrettyText.cook(raw, user_id: current_user.id) }
    end
  end
end
