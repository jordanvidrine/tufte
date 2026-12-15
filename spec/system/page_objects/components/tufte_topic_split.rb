# frozen_string_literal: true

module PageObjects
  module Components
    class TufteTopicSplit < PageObjects::Components::Base
      def has_list_beside_topic?
        has_css?("body.has-topic-split .topics-column .topic-list-item")
      end

      def open_topic_from_list(topic)
        find(".topic-list-item[data-topic-id='#{topic.id}'] a.raw-topic-link").click
        self
      end

      def close_topic
        find(".topic-breadcrumb__close-split").click
        self
      end
    end
  end
end
