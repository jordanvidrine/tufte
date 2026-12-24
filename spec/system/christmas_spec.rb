# frozen_string_literal: true

require_relative "page_objects/components/tufte_christmas"

RSpec.describe "Christmas mode" do
  fab!(:user)

  let(:christmas) { PageObjects::Components::TufteChristmas.new }

  before do
    upload_theme_or_component
    sign_in(user)
  end

  it "is turned on by the tree, kept on a reload, and turned off again" do
    visit("/latest")
    expect(christmas).to have_no_christmas
    expect(christmas).to have_no_fire

    christmas.click_tree
    expect(christmas).to have_christmas
    expect(christmas).to have_fire

    visit("/latest")
    expect(christmas).to have_christmas

    christmas.click_radio
    expect(christmas).to have_radio_on

    christmas.click_radio
    expect(christmas).to have_radio_off

    christmas.click_tree
    expect(christmas).to have_no_christmas
    expect(christmas).to have_no_fire
  end
end
