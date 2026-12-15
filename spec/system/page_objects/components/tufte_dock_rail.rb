# frozen_string_literal: true

module PageObjects
  module Components
    class TufteDockRail < PageObjects::Components::Base
      RAIL = ".dock-rail"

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
        has_no_css?(".notifications-dock")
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
