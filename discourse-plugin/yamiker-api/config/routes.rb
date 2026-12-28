# frozen_string_literal: true

YamikerApi::Engine.routes.draw do
  get "/yamiker/bootstrap" => "hub#bootstrap", defaults: { format: :json }
  get "/yamiker/feed" => "hub#feed", defaults: { format: :json }
  get "/yamiker/wiki" => "hub#wiki", defaults: { format: :json }
  get "/yamiker/toolbox" => "hub#toolbox", defaults: { format: :json }
end

Discourse::Application.routes.draw do
  mount ::YamikerApi::Engine, at: "/"
end
