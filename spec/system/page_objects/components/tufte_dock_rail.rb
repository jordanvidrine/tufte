# frozen_string_literal: true

module PageObjects
  module Components
    class TufteDockRail < PageObjects::Components::Base
      RAIL = ".dock-rail"
      MENU = ".dock-rail-tools"

      # Adds each tool, or takes it off when it's on the rail
      def toggle_tools(*items)
        open_menu
        items.each { |item| find("#{MENU} .dock-rail-tools__item.--#{item}").click }
        close_menu
      end

      def open_menu
        find("#{RAIL} .dock-rail__add").click
        self
      end

      def close_menu
        find("#{RAIL} .dock-rail__add.-expanded").click
        has_no_css?(MENU)
        self
      end

      def has_tool_offered?(item)
        has_css?("#{MENU} .dock-rail-tools__item.--#{item}")
      end

      def has_no_tool_offered?(item)
        has_css?(MENU) && has_no_css?("#{MENU} .dock-rail-tools__item.--#{item}")
      end

      def open(item)
        find("#{RAIL} .dock-rail__item.--#{item}").click
        self
      end

      def resume_draft
        find("#{RAIL} .dock-rail__item.--new_topic").click
        self
      end

      def has_item?(item)
        has_css?("#{RAIL} .dock-rail__item.--#{item}")
      end

      def has_no_item?(item)
        has_no_css?("#{RAIL} .dock-rail__item.--#{item}")
      end

      def has_no_rail?
        has_no_css?(RAIL)
      end

      def has_draft_put_away?
        has_css?("#{RAIL} .dock-rail__item.--new_topic .siderail__dot")
      end

      def has_no_panel?
        has_no_css?(".activity-dock")
      end

      def has_no_bookmarks?
        has_css?(".bookmarks-column .empty-state")
      end

      def has_bookmark?(bookmark)
        has_css?(".bookmarks-column .bookmark-list-item", text: bookmark.bookmarkable.topic.title)
      end
    end
  end
end
