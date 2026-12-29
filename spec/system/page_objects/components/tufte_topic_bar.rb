# frozen_string_literal: true

module PageObjects
  module Components
    class TufteTopicBar < PageObjects::Components::Base
      CATEGORY_NAME = ".topic-breadcrumb__segment.--category:not(.--ancestor) .badge-category__name"

      # The space from the end of the name's text to the end of its segment, in
      # pixels: positive for a gap, negative where the name is cut off
      def space_after_category_name
        find(CATEGORY_NAME).evaluate_script(<<~JS)
          (() => {
            const text = document.createRange();
            text.selectNodeContents(this);
            const segment = this.closest(".topic-breadcrumb__segment");
            return segment.getBoundingClientRect().right - text.getBoundingClientRect().right;
          })()
        JS
      end
    end
  end
end
