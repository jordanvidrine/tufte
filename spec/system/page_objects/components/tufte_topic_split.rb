# frozen_string_literal: true

module PageObjects
  module Components
    class TufteTopicSplit < PageObjects::Components::Base
      def has_list_beside_topic?
        has_css?("body.has-topic-split .topics-column .topic-list-item")
      end

      def has_chat_beside_topic?(topic)
        has_css?("body.has-topic-split.has-content-chat .chat-drawer .chat-channel") &&
          has_topic_in_column?(topic) && has_no_css?(".topic-split__list")
      end

      def has_topic_in_column?(topic)
        has_css?("body.has-topic-split #topic-title, body.has-topic-split .topic-breadcrumb") &&
          has_css?("#main-outlet [data-topic-id='#{topic.id}']")
      end

      def has_no_chat_beside_topic?
        has_no_css?("body.has-content-chat")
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
