# frozen_string_literal: true

module ::YamikerApi
  class Engine < ::Rails::Engine
    engine_name PLUGIN_NAME
    isolate_namespace YamikerApi
    config.autoload_paths << File.join(config.root, "lib")
  end
end
