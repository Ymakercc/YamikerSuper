# frozen_string_literal: true

YamikerApi::Engine.routes.draw do
  get "/yamiker/bootstrap" => "hub#bootstrap", :defaults => { format: :json }
  get "/yamiker/feed" => "hub#feed", :defaults => { format: :json }
  get "/yamiker/wiki" => "hub#wiki", :defaults => { format: :json }
  get "/yamiker/toolbox" => "hub#toolbox", :defaults => { format: :json }
  post "/yamiker/preview" => "preview#create", :defaults => { format: :json }

  scope "/yamiker/manage", defaults: { format: :json } do
    get "/topics/:id" => "manage#show_topic", :constraints => { id: /\d+/ }
    put "/topics/:id" => "manage#update_topic", :constraints => { id: /\d+/ }
    get "/spaces" => "manage#spaces"
    put "/spaces/:id" => "manage#update_space", :constraints => { id: /\d+/ }
  end
end

Discourse::Application.routes.draw { mount ::YamikerApi::Engine, at: "/" }
