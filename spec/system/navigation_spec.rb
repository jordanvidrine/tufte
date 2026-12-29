# frozen_string_literal: true

require_relative "page_objects/components/tufte_sidebar"
require_relative "page_objects/components/tufte_timeline"
require_relative "page_objects/components/tufte_topic_bar"

RSpec.describe "Navigation in the app frame" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:admin)
  fab!(:topic, :topic_with_op)

  let(:sidebar) { PageObjects::Components::TufteSidebar.new }
  let(:timeline) { PageObjects::Components::TufteTimeline.new }
  let(:login_page) { PageObjects::Pages::Login.new }

  before { upload_theme_or_component }

  it "logs in from the sidebar" do
    visit("/latest")
    sidebar.click_login

    expect(login_page).to be_open
    expect(page).to have_no_css(".dock-rail")
    expect(page).to have_no_css(".topic-breadcrumb.--page")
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

  it "saves a title from its field, and Enter elsewhere in the form does its own thing" do
    original_title = topic.title
    sign_in(admin)
    visit(topic.relative_url)

    find(".topic-breadcrumb__segment.--title .topic-breadcrumb__link").click
    find(".topic-breadcrumb__title-field input").fill_in(with: "A title changed and then cancelled")
    find(".topic-breadcrumb__edit-form .cancel-edit").send_keys(:enter)

    expect(page).to have_no_css(".topic-breadcrumb__edit-form")
    expect(topic.reload.title).to eq(original_title)

    find(".topic-breadcrumb__segment.--title .topic-breadcrumb__link").click
    find(".topic-breadcrumb__title-field input").fill_in(with: "A title saved from the keyboard")
    find(".topic-breadcrumb__title-field input").send_keys(:enter)

    expect(page).to have_css(".topic-breadcrumb__title", text: "A title saved from the keyboard")
    expect(topic.reload.title).to eq("A title saved from the keyboard")
  end

  it "fits a short category name exactly beside a long title", mobile: true do
    parent = Fabricate(:category)
    category = Fabricate(:category, name: "AI", parent_category: parent)
    topic.update!(
      category: category,
      title: "A title much too long to fit in the bar on a phone " * 2,
    )
    visit(topic.relative_url)

    expect(PageObjects::Components::TufteTopicBar.new.space_after_category_name).to be_within(1).of(
      0,
    )
  end

  it "shows a list's path and views in the list bar alone" do
    category = Fabricate(:category)
    tag = Fabricate(:tag)
    Fabricate(:topic, category: category, tags: [tag])
    sign_in(user)

    visit("/latest")
    expect(page).to have_css(".topic-breadcrumb.--list")
    expect(page).to have_no_css(".category-breadcrumb")
    expect(page).to have_no_css("#navigation-bar li")

    visit("/tags/c/#{category.slug}/#{category.id}/#{tag.name}/#{tag.id}")
    expect(page).to have_css(".topic-breadcrumb.--list")
    expect(page).to have_no_css(".topic-breadcrumb.--page")
    expect(page).to have_no_css("#navigation-bar li")
  end
end
