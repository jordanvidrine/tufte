# frozen_string_literal: true

module PageObjects
  module Components
    class TufteChristmas < PageObjects::Components::Base
      TREE = ".siderail__christmas"
      RADIO = ".hearth__radio"

      def click_tree
        find(TREE).click
        self
      end

      def click_radio
        find(RADIO).click
        self
      end

      def has_christmas?
        has_css?("html.christmas-mode:not(.look-travel)") && has_css?("#{TREE}[aria-pressed='true']")
      end

      def has_no_christmas?
        has_css?("html:not(.christmas-mode, .look-travel)") &&
          has_css?("#{TREE}[aria-pressed='false']")
      end

      def has_fire?
        has_css?(".sidebar-wrapper .hearth canvas")
      end

      def has_no_fire?
        has_no_css?(".hearth")
      end

      def has_radio_on?
        has_css?("#{RADIO}[aria-pressed='true']")
      end

      def has_radio_off?
        has_css?("#{RADIO}[aria-pressed='false']")
      end
    end
  end
end
