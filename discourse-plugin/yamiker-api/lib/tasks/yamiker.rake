# frozen_string_literal: true

# Rake would run the block twice when Discourse loads this file twice.
Rake::Task["yamiker:setup"].clear if Rake::Task.task_defined?("yamiker:setup")

desc "Create the default YamikerSuper spaces that do not exist yet. Existing content is not changed."
task "yamiker:setup" => :environment do
  created, skipped = YamikerApi::DefaultSpaces.create_missing
  puts "已创建空间：#{created.presence&.join("、") || "无"}"
  puts "已存在，未改动：#{skipped.presence&.join("、") || "无"}"
  puts "社区名称和语言请在 Discourse 后台设置。" if SiteSetting.default_locale != "zh_CN"
end
