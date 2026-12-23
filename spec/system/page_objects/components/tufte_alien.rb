# frozen_string_literal: true

module PageObjects
  module Components
    class TufteAlien < PageObjects::Components::Base
      ALIEN = ".siderail__alien"

      def click
        find(ALIEN).click
        self
      end

      def hover
        find(ALIEN).hover
        self
      end

      def has_speech?
        has_css?("#{ALIEN} .alien-speech__letter.--settled")
      end

      def has_alien_mode?
        has_css?("html.alien-mode:not(.alien-travel)") && has_css?("#{ALIEN}[aria-pressed='true']")
      end

      def has_no_alien_mode?
        has_css?("html:not(.alien-mode, .alien-travel)") &&
          has_css?("#{ALIEN}[aria-pressed='false']")
      end
    end
  end
end
