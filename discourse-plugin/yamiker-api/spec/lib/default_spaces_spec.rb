# frozen_string_literal: true

RSpec.describe YamikerApi::DefaultSpaces do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }

  before { SiteSetting.yamiker_api_enabled = true }

  it "creates the missing spaces once and leaves existing categories alone" do
    existing = Fabricate(:category, slug: "ai-thinking", name: "My own name")

    created, skipped = described_class.create_missing
    expect(created.size).to eq(described_class::SPACES.size - 1)
    expect(skipped).to eq(["ai-thinking"])
    expect(existing.reload.name).to eq("My own name")
    expect(existing.custom_fields).to be_empty

    expect { expect(described_class.create_missing.first).to be_empty }.not_to change {
      [Category.count, Topic.count, User.count]
    }
  end

  it "lets members reply but not start topics in curated spaces" do
    described_class.create_missing
    wiki = Category.find_by(slug: "ys-wiki")
    forum = Category.find_by(slug: "ys-qa")
    guardian = Guardian.new(user)

    expect(guardian.can_create_topic_on_category?(wiki)).to eq(false)
    expect(guardian.can_create_topic_on_category?(forum)).to eq(true)
    expect(guardian.can_create_post_on_topic?(Fabricate(:topic, category: wiki))).to eq(true)
    expect(Guardian.new.can_see_category?(wiki)).to eq(true)
  end
end
