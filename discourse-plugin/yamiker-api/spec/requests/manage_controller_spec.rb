# frozen_string_literal: true

RSpec.describe YamikerApi::ManageController do
  fab!(:admin)
  fab!(:moderator)
  fab!(:user)
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, category: category) }

  let(:topic_path) { "/yamiker/manage/topics/#{topic.id}.json" }
  let(:space_path) { "/yamiker/manage/spaces/#{category.id}.json" }
  let(:settings) do
    {
      featured: true,
      read_minutes: 12,
      wiki: {
        track: "study",
        order: 3,
      },
      tool: {
        category: "coding",
        pricing: "免费",
        verdict: "值得一试",
        url: "https://example.com/a?b=1",
        pick: true,
      },
    }
  end

  before { SiteSetting.yamiker_api_enabled = true }

  shared_examples "no access" do |status|
    it "rejects every request and changes nothing" do
      get topic_path
      expect(response.status).to eq(status)
      put topic_path, params: settings, as: :json
      expect(response.status).to eq(status)
      get "/yamiker/manage/spaces.json"
      expect(response.status).to eq(status)
      put space_path, params: { enabled: true, group: "A" }, as: :json
      expect(response.status).to eq(status)

      expect(topic.reload.custom_fields).to be_empty
      expect(category.reload.custom_fields).to be_empty
    end
  end

  context "when anonymous" do
    include_examples "no access", 403
  end

  context "when signed in as a member" do
    before { sign_in(user) }
    include_examples "no access", 403
  end

  context "when signed in as a moderator" do
    before { sign_in(moderator) }
    include_examples "no access", 403
  end

  context "when signed in as an admin" do
    before { sign_in(admin) }

    it "saves, lists and removes topic settings" do
      put topic_path, params: settings, as: :json
      expect(response.status).to eq(200)

      get topic_path
      expect(response.parsed_body.deep_symbolize_keys).to eq(settings.merge(id: topic.id))
      get "/yamiker/wiki.json"
      expect(response.parsed_body["guides"].map { |g| g["id"] }).to eq([topic.id])
      get "/yamiker/toolbox.json"
      expect(response.parsed_body["tools"][0]).to include("id" => topic.id, "is_pick" => true)

      put topic_path, params: { featured: false, read_minutes: nil, wiki: nil, tool: nil }, as: :json
      expect(response.status).to eq(200)
      expect(topic.reload.custom_fields).to be_empty
      get "/yamiker/wiki.json"
      expect(response.parsed_body["guides"]).to be_empty

      expect(UserHistory.where(custom_type: "yamiker_topic_settings").count).to eq(2)
    end

    it "keeps custom fields of other plugins" do
      topic.custom_fields["other"] = "x"
      topic.save_custom_fields(true)

      put topic_path, params: settings, as: :json
      expect(topic.reload.custom_fields).to include("other" => "x", "ys_wiki_track" => "study")
    end

    it "rejects invalid values" do
      [
        { wiki: { track: "other" } },
        { wiki: { track: "dev", order: "abc" } },
        { read_minutes: 0 },
        { tool: { category: "other" } },
        { tool: { category: "coding", url: "javascript:alert(1)" } },
        { tool: { category: "coding", url: "https://" } },
        { tool: { category: "coding", verdict: "a" * 301 } },
      ].each do |params|
        put topic_path, params: params, as: :json
        expect(response.status).to eq(400), params.inspect
      end
      expect(topic.reload.custom_fields).to be_empty
    end

    it "does not accept private messages" do
      message = Fabricate(:private_message_topic)
      put "/yamiker/manage/topics/#{message.id}.json", params: settings, as: :json
      expect(response.status).to eq(404)
    end

    it "turns a category into a space and back" do
      put space_path, params: { enabled: true, group: " 广场 ", order: 4 }, as: :json
      expect(response.status).to eq(200)
      get "/yamiker/bootstrap.json"
      expect(response.parsed_body["spaces"]).to contain_exactly(
        include("id" => category.id, "group" => "广场", "order" => 4, "can_create_topic" => true),
      )

      put space_path, params: { enabled: true, group: "" }, as: :json
      expect(response.status).to eq(400)

      put space_path, params: { enabled: false }, as: :json
      get "/yamiker/manage/spaces.json"
      expect(response.parsed_body["spaces"].find { |s| s["id"] == category.id }).to include(
        "enabled" => false,
      )
      get "/yamiker/bootstrap.json"
      expect(response.parsed_body["spaces"]).to be_empty
    end
  end
end
