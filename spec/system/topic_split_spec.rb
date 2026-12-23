# frozen_string_literal: true

require_relative "page_objects/components/tufte_siderail"
require_relative "page_objects/components/tufte_topic_split"

RSpec.describe "Topic beside its list" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:category)
  fab!(:tag)
  fab!(:topic) { Fabricate(:topic, category: category, tags: [tag]) }
  fab!(:post) { Fabricate(:post, topic: topic) }

  let(:split) { PageObjects::Components::TufteTopicSplit.new }

  before do
    upload_theme_or_component
    sign_in(user)
  end

  it "opens a topic beside a list when visited directly" do
    visit(topic.relative_url)

    expect(split).to have_list_beside_topic
  end

  it "closes a topic back to the exact list it was opened from" do
    list_path = "/tags/c/#{category.slug}/#{category.id}/none/#{tag.name}/#{tag.id}"
    visit(list_path)

    split.open_topic_from_list(topic)
    expect(split).to have_list_beside_topic

    split.close_topic

    expect(page).to have_current_path(list_path)
  end

  context "when going to chat" do
    let(:siderail) { PageObjects::Components::TufteSiderail.new }
    let(:composer) { PageObjects::Components::Composer.new }
    let(:topic_page) { PageObjects::Pages::Topic.new }

    before do
      skip("needs the chat plugin") if !defined?(::Chat)

      SiteSetting.chat_enabled = true
      SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone]
      Fabricate(:chat_channel).add(user)
      visit(topic.relative_url)
      expect(split).to have_list_beside_topic
      siderail.open_chat
    end

    it "opens chat in the list's place, and in full once the topic closes" do
      expect(split).to have_chat_beside_topic(topic)
      expect(siderail).to have_chat_active
      expect(siderail).to have_sidebar_section("chat-channels")

      split.close_topic

      expect(page).to have_css(".full-page-chat")
      expect(split).to have_no_chat_beside_topic
    end

    it "puts chat back beside the topic after a reply" do
      expect(split).to have_chat_beside_topic(topic)

      topic_page.click_reply_button
      expect(composer).to be_opened
      expect(split).to have_no_chat_beside_topic

      composer.close

      expect(split).to have_chat_beside_topic(topic)
    end
  end
end
