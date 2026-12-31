# frozen_string_literal: true

module PageObjects
  module Components
    class TufteDockRail < PageObjects::Components::Base
      RAIL = ".dock-rail"
      TOOLS = ".dock-rail-tools"

      # Adds each tool, or takes it off when it's on the rail
      def toggle_tools(*items)
        tools.open
        items.each { |item| tools.select(item) }
        tools.close
        self
      end

      def open_menu
        tools.open
        self
      end

      def has_tool_offered?(item)
        has_css?(option(item))
      end

      def has_no_tool_offered?(item)
        has_css?("#{TOOLS} [role='option']") && has_no_css?(option(item))
      end

      def open(item)
        find("#{RAIL} .dock-rail__item.--#{item}").click
        self
      end

      def resume_draft
        find("#{RAIL} .dock-rail__item.--new_topic").click
        self
      end

      # What core sets on iPad, where the keyboard leaves this much in view
      def emulate_ipad(visible_height:)
        page.execute_script(<<~JS, visible_height)
          const root = document.documentElement;
          root.classList.add("ipados-device");
          root.style.setProperty("--composer-vh", `${arguments[0] / 100}px`);
        JS
        self
      end

      def has_docked_composer_within?(height)
        has_css?("body.has-docked-composer #reply-control.open") do |card|
          top, bottom =
            card.evaluate_script(
              "(({ top, bottom }) => [top, bottom])(this.getBoundingClientRect())",
            )
          top >= 0 && bottom > top && bottom <= height
        end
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

      private

      def tools
        PageObjects::Components::UiKit::DSelect.by_identifier("dock-rail-tools")
      end

      def option(item)
        "#{TOOLS} [role='option'][data-value='#{item}']"
      end
    end
  end
end
