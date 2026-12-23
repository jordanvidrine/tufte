# frozen_string_literal: true

require_relative "page_objects/components/tufte_alien"

RSpec.describe "Alien mode" do
  fab!(:user)

  let(:alien) { PageObjects::Components::TufteAlien.new }

  before do
    upload_theme_or_component
    sign_in(user)
  end

  it "is turned on by the alien, kept on a reload, and turned off again" do
    visit("/latest")
    expect(alien).to have_no_alien_mode

    alien.hover
    expect(alien).to have_speech

    alien.click
    expect(alien).to have_alien_mode

    visit("/latest")
    expect(alien).to have_alien_mode

    alien.click
    expect(alien).to have_no_alien_mode
  end
end
