# frozen_string_literal: true

module PageObjects
  module Components
    class TufteSiderail < PageObjects::Components::Base
      RAIL = ".siderail"

      def open_live_rooms
        find("#{RAIL} .siderail__item[href^='/live/r/']").click
        self
      end

      def open_chat
        find("#{RAIL} .siderail__item[href^='/chat']").click
        self
      end

      def has_chat_active?
        has_css?("#{RAIL} .siderail__item.is-active[href^='/chat']")
      end

      def has_live_rooms?
        has_css?("#{RAIL} .siderail__item[href^='/live/r/']")
      end

      def has_no_live_rooms?
        has_css?(RAIL) && has_no_css?("#{RAIL} .siderail__item[href^='/live/r/']")
      end

      def has_live_rooms_active?
        has_css?("#{RAIL} .siderail__item.is-active[href^='/live/r/']")
      end

      def has_sidebar_section?(name)
        has_css?(".sidebar-section[data-section-name='#{name}']")
      end

      def has_no_sidebar_section?(name)
        has_no_css?(".sidebar-section[data-section-name='#{name}']")
      end

      def has_only_sidebar_section?(name)
        has_sidebar_section?(name) &&
          has_no_css?(".sidebar-section:not([data-section-name='#{name}'])") &&
          has_no_css?(".sidebar-add-section")
      end
    end
  end
end
