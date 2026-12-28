# frozen_string_literal: true

RSpec.describe YamikerApi::HubController do
  fab!(:member, :user)
  fab!(:outsider, :user)
  fab!(:admin)
  fab!(:group) { Fabricate(:group, users: [member]) }

  fab!(:public_space) { Fabricate(:category, name: "Public space", slug: "public-space") }
  fab!(:private_space) do
    Fabricate(:private_category, group: group, name: "Private space", slug: "private-space")
  end

  fab!(:public_topic) do
    Fabricate(:topic, category: public_space, title: "A topic everyone can read")
  end
  fab!(:private_topic) do
    Fabricate(:topic, category: private_space, title: "A topic only for members")
  end
  fab!(:unlisted_topic) do
    Fabricate(:topic, category: public_space, title: "An unlisted topic in public", visible: false)
  end
  fab!(:private_message) do
    Fabricate(:private_message_topic, title: "A private message between users")
  end

  before do
    SiteSetting.yamiker_api_enabled = true

    [public_space, private_space].each do |category|
      category.custom_fields["ys_space_group"] = "Spaces"
      category.save_custom_fields(true)
    end

    [public_topic, private_topic, unlisted_topic, private_message].each do |topic|
      topic.custom_fields["ys_wiki_track"] = "mindset"
      topic.custom_fields["ys_tool_category"] = "coding"
      topic.save_custom_fields(true)
    end
  end

  def ids(path, key)
    get path
    expect(response.status).to eq(200)
    response.parsed_body[key].map { |item| item["id"] }
  end

  shared_examples "public content only" do
    it "hides restricted topics and spaces from every endpoint" do
      expect(ids("/yamiker/feed.json", "topics")).to contain_exactly(public_topic.id)
      expect(ids("/yamiker/feed.json?space=private-space", "topics")).to be_empty
      expect(ids("/yamiker/wiki.json", "guides")).to contain_exactly(public_topic.id)
      expect(ids("/yamiker/toolbox.json", "tools")).to contain_exactly(public_topic.id)
      expect(ids("/yamiker/bootstrap.json", "spaces")).to contain_exactly(public_space.id)
      expect(response.parsed_body["stats"]).to eq("discussions" => 1, "wiki" => 1, "tools" => 1)
    end
  end

  shared_examples "public and private content" do
    it "includes the restricted topics and spaces" do
      topic_ids = [public_topic.id, private_topic.id]

      expect(ids("/yamiker/feed.json", "topics")).to match_array(topic_ids)
      expect(ids("/yamiker/feed.json?space=private-space", "topics")).to eq([private_topic.id])
      expect(ids("/yamiker/wiki.json", "guides")).to match_array(topic_ids)
      expect(ids("/yamiker/toolbox.json", "tools")).to match_array(topic_ids)
      expect(ids("/yamiker/bootstrap.json", "spaces")).to contain_exactly(
        public_space.id,
        private_space.id,
      )
      expect(response.parsed_body["stats"]).to eq("discussions" => 2, "wiki" => 2, "tools" => 2)
    end
  end

  context "when anonymous" do
    include_examples "public content only"
  end

  context "when signed in without access to the private space" do
    before { sign_in(outsider) }

    include_examples "public content only"
  end

  context "when signed in as a member of the private space" do
    before { sign_in(member) }

    include_examples "public and private content"
  end

  context "when signed in as an admin" do
    before { sign_in(admin) }

    include_examples "public and private content"
  end

  describe "#feed" do
    it "pages through topics and reports the total" do
      stub_const(YamikerApi::HubController, "PAGE_SIZE", 2) do
        topics = [public_topic] + Fabricate.times(2, :topic, category: public_space)

        first_page = ids("/yamiker/feed.json", "topics")
        expect(first_page.size).to eq(2)
        expect(response.parsed_body).to include("total" => 3, "has_more" => true)

        second_page = ids("/yamiker/feed.json?page=1", "topics")
        expect(response.parsed_body).to include("total" => 3, "has_more" => false)
        expect(first_page + second_page).to match_array(topics.map(&:id))
      end
    end

    it "features only marked essays, also when they are not on the page" do
      get "/yamiker/feed.json"
      expect(response.parsed_body["featured"]).to be_nil

      public_topic.custom_fields["ys_featured_essay"] = "true"
      public_topic.save_custom_fields(true)
      public_topic.update!(created_at: 1.year.ago)
      Fabricate(:topic, category: public_space)

      stub_const(YamikerApi::HubController, "PAGE_SIZE", 1) { get "/yamiker/feed.json" }
      expect(response.parsed_body["featured"]["id"]).to eq(public_topic.id)
    end

    it "does not feature a restricted essay for visitors" do
      private_topic.custom_fields["ys_featured_essay"] = "true"
      private_topic.save_custom_fields(true)

      get "/yamiker/feed.json"
      expect(response.parsed_body["featured"]).to be_nil
    end

    it "leaves out the category description topic" do
      public_space.create_category_definition
      expect(public_space.reload.topic_id).to be_present

      expect(ids("/yamiker/feed.json", "topics")).to contain_exactly(public_topic.id)
    end

    it "returns excerpts as plain text" do
      public_topic.update!(excerpt: "Use &lt;dialog&gt; &amp; <b>more</b>&hellip;")

      get "/yamiker/feed.json"
      expect(response.parsed_body["topics"][0]["excerpt"]).to eq("Use <dialog> & more…")
    end
  end
end
