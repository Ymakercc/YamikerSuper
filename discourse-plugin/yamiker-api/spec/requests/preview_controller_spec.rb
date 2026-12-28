# frozen_string_literal: true

RSpec.describe YamikerApi::PreviewController do
  fab!(:user)

  before { SiteSetting.yamiker_api_enabled = true }

  it "requires login" do
    post "/yamiker/preview.json", params: { raw: "hello" }
    expect(response.status).to eq(403)
  end

  it "renders Markdown and removes scripts" do
    sign_in(user)
    post "/yamiker/preview.json",
         params: {
           raw: "**bold** <script>alert(1)</script><img src=x onerror=alert(1)>",
         }
    expect(response.status).to eq(200)
    cooked = response.parsed_body["cooked"]
    expect(cooked).to include("<strong>bold</strong>")
    expect(cooked).not_to match(/script|onerror/)
  end

  it "limits the length" do
    sign_in(user)
    SiteSetting.max_post_length = 100
    post "/yamiker/preview.json", params: { raw: "a" * 101 }
    expect(response.status).to eq(400)
  end
end
