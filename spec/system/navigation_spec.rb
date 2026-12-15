# frozen_string_literal: true

require_relative "page_objects/components/tufte_sidebar"
require_relative "page_objects/components/tufte_timeline"

RSpec.describe "Navigation in the app frame" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:topic, :topic_with_op)

  let(:sidebar) { PageObjects::Components::TufteSidebar.new }
  let(:timeline) { PageObjects::Components::TufteTimeline.new }
  let(:login_page) { PageObjects::Pages::Login.new }

  before { upload_theme_or_component }

  it "logs in from the sidebar" do
    visit("/latest")
    sidebar.click_login

    expect(login_page).to be_open
  end

  it "opens search from the keyboard while the sidebar is collapsed" do
    sign_in(user)
    visit("/latest")
    sidebar.collapse

    expect(sidebar).to have_collapsed_sidebar

    sidebar.open_search_with_keyboard

    expect(sidebar).to have_search_open
  end

  it "moves through a topic with the timeline's keys" do
    Fabricate.times(29, :post, topic: topic, raw: "A post long enough to fill some height. " * 8)
    sign_in(user)
    visit(topic.relative_url)

    timeline.press(:end)
    expect(timeline).to have_position(30)

    timeline.press(:home)
    expect(timeline).to have_position(1)
  end
end
