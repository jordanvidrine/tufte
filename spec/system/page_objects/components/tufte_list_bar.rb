# frozen_string_literal: true

module PageObjects
  module Components
    class TufteListBar < PageObjects::Components::Base
      TRIGGER = ".topic-breadcrumb.--list .list-views-menu__trigger"
      SUBSET = ".list-views-menu__subset"

      def pick_subset(name)
        find(TRIGGER).click
        find("#{SUBSET} a", text: name).click
        self
      end

      def open_views
        find(TRIGGER).click
        self
      end

      def close_views
        find(TRIGGER).click
        has_no_css?(SUBSET)
        self
      end

      def has_view?(name)
        has_css?(TRIGGER, text: name)
      end

      def has_no_views_menu?
        has_css?(".topic-breadcrumb.--list") && has_no_css?(TRIGGER)
      end

      def has_indented_subsets?
        has_css?("#{SUBSET}.--nested", count: 3)
      end

      def has_no_indented_subsets?
        has_css?(SUBSET, count: 3) && has_no_css?("#{SUBSET}.--nested")
      end

      def has_only_dismiss_button?
        has_css?("#dismiss-new-top") && has_no_css?("#dismiss-new-bottom")
      end

      def has_choice?(name)
        has_css?(".list-views-menu-content a", text: name)
      end
    end
  end
end
