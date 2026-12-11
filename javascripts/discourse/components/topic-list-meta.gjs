import Component from "@glimmer/component";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import { relativeAge } from "discourse/lib/formatter";
import { and } from "discourse/truth-helpers";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import dNumber from "discourse/ui-kit/helpers/d-number";
import { i18n } from "discourse-i18n";

/**
 * @component TopicListMeta
 * On desktop, in place of core's columns (basic.gjs) and once a topic has
 * replies: its reply count and who replied last, after its category and
 * tags. Core marks the latest of a topic's posters.
 *
 * @param {object} outletArgs - Core's: `topic`.
 */
export default class TopicListMeta extends Component {
  @service site;

  get topic() {
    return this.args.outletArgs.topic;
  }

  get lastReplier() {
    return this.topic.posters?.find((poster) =>
      poster.extras?.includes("latest")
    )?.user;
  }

  get lastReplyText() {
    return i18n(themePrefix("topic_list_meta.last_reply"), {
      username: this.lastReplier.username,
      time: relativeAge(new Date(this.topic.last_posted_at), {
        format: "medium-with-ago",
        wrapInSpan: false,
      }),
    });
  }

  <template>
    {{#if (and this.site.desktopView this.topic.replyCount)}}
      <span class="topic-list-meta">
        <span
          aria-label={{i18n
            "topic.reply_count_link"
            count=this.topic.replyCount
          }}
          class="topic-list-meta__replies"
        >
          {{dIcon "far-comment"}}
          {{dNumber this.topic.replyCount noTitle="true"}}
        </span>
        {{#if this.lastReplier}}
          <a
            class="topic-list-meta__last-reply"
            href={{this.topic.lastPostUrl}}
            title={{trustHTML this.topic.bumpedAtTitle}}
          >{{this.lastReplyText}}</a>
        {{/if}}
      </span>
    {{/if}}
  </template>
}
