# frozen_string_literal: true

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
end
