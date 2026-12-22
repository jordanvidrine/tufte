# frozen_string_literal: true

require_relative "page_objects/components/tufte_siderail"

RSpec.describe "Siderail" do
  fab!(:admin)

  let(:siderail) { PageObjects::Components::TufteSiderail.new }

  before do
    skip("needs the live plugin") if !defined?(::Live::Room)

    upload_theme_or_component
    SiteSetting.live_enabled = true
    sign_in(admin)
  end

  it "shows live rooms in the sidebar only in their own place" do
    Fabricate(:live_room, public: true)

    visit("/latest")
    expect(siderail).to have_live_rooms
    expect(siderail).to have_sidebar_section("categories")
    expect(siderail).to have_no_sidebar_section("live-rooms")

    siderail.open_live_rooms
    expect(siderail).to have_live_rooms_active
    expect(siderail).to have_only_sidebar_section("live-rooms")
  end

  it "leaves live rooms out of chat's sidebar" do
    skip("needs the chat plugin") if !defined?(::Chat)

    SiteSetting.chat_enabled = true
    Fabricate(:live_room, public: true)

    visit("/chat/browse/open")
    expect(siderail).to have_live_rooms
    expect(siderail).to have_sidebar_section("chat-channels")
    expect(siderail).to have_no_sidebar_section("live-rooms-chat")
  end

  it "keeps the section for a user who can create a room but has none to go to" do
    Live::Room.destroy_all
    Fabricate(:live_room, public: false)
    sign_in(Fabricate(:user, trust_level: TrustLevel[2], refresh_auto_groups: true))

    visit("/latest")

    expect(siderail).to have_no_live_rooms
    expect(siderail).to have_sidebar_section("live-rooms")
  end
end
