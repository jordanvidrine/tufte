# frozen_string_literal: true

require_relative "page_objects/components/tufte_dock_rail"

RSpec.describe "Dock rail" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:post)

  let(:rail) { PageObjects::Components::TufteDockRail.new }
  let(:composer) { PageObjects::Components::Composer.new }
  let(:topic_page) { PageObjects::Pages::Topic.new }

  before do
    upload_theme_or_component
    sign_in(user)
  end

  it "starts with notifications, and keeps the tools added to it" do
    visit("/latest")

    expect(rail).to have_item(:notifications)
    expect(rail).to have_no_item(:bookmarks)

    rail.toggle_tools(:bookmarks, :new_topic)
    expect(rail).to have_item(:bookmarks)
    expect(rail).to have_item(:new_topic)

    visit("/latest")
    expect(rail).to have_item(:bookmarks)

    rail.toggle_tools(:bookmarks)
    expect(rail).to have_no_item(:bookmarks)
    expect(rail).to have_item(:new_topic)
  end

  it "lets a user who can only reply resume a minimized reply" do
    SiteSetting.create_topic_allowed_groups = Group::AUTO_GROUPS[:staff]

    topic_page.visit_topic(post.topic)
    topic_page.click_reply_button
    composer.fill_content("A reply worth keeping for later")
    composer.minimize

    expect(rail).to have_draft_put_away

    rail.resume_draft

    expect(composer).to be_opened
    expect(composer).to have_content("A reply worth keeping for later")
  end

  it "keeps the docked composer in view on iPad, above its keyboard" do
    topic_page.visit_topic(post.topic)
    rail.emulate_ipad(visible_height: 500)
    topic_page.click_reply_button

    expect(composer).to be_opened
    expect(rail).to have_docked_composer_within(500)
  end

  it "offers bookmarks before the first one, and shows it once made" do
    visit("/latest")
    rail.toggle_tools(:bookmarks)
    rail.open(:bookmarks)

    expect(rail).to have_no_bookmarks

    bookmark =
      BookmarkManager.new(user).create_for(bookmarkable_id: post.id, bookmarkable_type: "Post")
    rail.open(:bookmarks)
    expect(rail).to have_no_panel
    rail.open(:bookmarks)

    expect(rail).to have_bookmark(bookmark)
  end

  it "appears once the window is wide enough" do
    resize_window(width: 900) do
      visit("/latest")
      expect(rail).to have_no_rail
    end

    expect(rail).to have_item(:notifications)
  end

  it "doesn't offer chat to a user who turned it off" do
    skip("needs the chat plugin") if !defined?(::Chat)

    SiteSetting.chat_enabled = true
    user.user_option.update!(chat_enabled: false)
    visit("/latest")
    rail.open_menu

    expect(rail).to have_tool_offered(:bookmarks)
    expect(rail).to have_no_tool_offered(:chat)
  end
end
