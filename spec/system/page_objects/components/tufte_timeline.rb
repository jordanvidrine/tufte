# frozen_string_literal: true

module PageObjects
  module Components
    class TufteTimeline < PageObjects::Components::Base
      SLIDER = ".horizontal-timeline[role='slider']"

      def press(key)
        find(SLIDER).send_keys(key)
        self
      end

      def has_position?(post_number)
        has_css?("#{SLIDER}[aria-valuenow='#{post_number}']")
      end
    end
  end
end
