# frozen_string_literal: true

require_relative "page_objects/components/tufte_list_bar"

RSpec.describe "New's types in the list bar" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:new_topic) { Fabricate(:post).topic }
  fab!(:topic_with_reply) { Fabricate(:new_reply_topic, current_user: user) }

  let(:list_bar) { PageObjects::Components::TufteListBar.new }
  let(:topic_list) { PageObjects::Components::TopicList.new }

  before do
    SiteSetting.enable_unified_new = true
    upload_theme_or_component
    sign_in(user)
  end

  context "with the mobile tab bar", mobile: true do
    before { SiteSetting.mobile_footer_navigation = true }

    it "shows the type in use, and changes it" do
      visit("/new")
      expect(list_bar).to have_view("All new")
      expect(topic_list).to have_topics(count: 2)

      list_bar.open_views
      expect(list_bar).to have_no_indented_subsets
      list_bar.close_views

      list_bar.pick_subset("Replies")
      expect(list_bar).to have_view("Replies (1)")
      expect(topic_list).to have_topic(topic_with_reply)
      expect(topic_list).to have_no_topic(new_topic)

      list_bar.pick_subset("Topics")
      expect(list_bar).to have_view("Topics (1)")
      expect(topic_list).to have_topic(new_topic)
      expect(topic_list).to have_no_topic(topic_with_reply)

      visit("/latest")
      expect(list_bar).to have_no_views_menu
    end
  end

  it "keeps them under New in the views menu on desktop" do
    visit("/new?subset=replies")
    expect(list_bar).to have_view("Replies (1)")

    list_bar.open_views
    expect(list_bar).to have_choice("Latest")
    expect(list_bar).to have_choice("Topics (1)")
    expect(list_bar).to have_indented_subsets
  end

  it "has the only dismiss button on desktop" do
    # Core repeats the button under lists of more than five topics
    Fabricate.times(4, :post)

    visit("/new")
    expect(topic_list).to have_topics(count: 6)
    expect(list_bar).to have_only_dismiss_button
  end
end
