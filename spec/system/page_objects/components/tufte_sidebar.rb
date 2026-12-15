# frozen_string_literal: true

module PageObjects
  module Components
    class TufteSidebar < PageObjects::Components::Base
      def collapse
        find(".sidebar-header__toggle").click
        self
      end

      def click_login
        find(".sidebar-user-panel__login").click
        self
      end

      def open_search_with_keyboard
        find("body").send_keys("/")
        self
      end

      def has_search_open?
        has_css?("#search-popover-input:focus")
      end

      def has_collapsed_sidebar?
        has_no_css?(".sidebar-header__toggle")
      end
    end
  end
end
