import Component from "@glimmer/component";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import { and } from "discourse/truth-helpers";
import DUserLink from "discourse/ui-kit/d-user-link";
import dAvatar from "discourse/ui-kit/helpers/d-avatar";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import dNumber from "discourse/ui-kit/helpers/d-number";
import { i18n } from "discourse-i18n";

/**
 * @component TopicListMeta
 * On desktop, a line under a topic's category and tags in place of core's
 * columns (basic.gjs), once it has replies: the reply count, then the other
 * posters. They are core's featured users, which count the rest of a
 * message's members; topic lists send no participant count for other
 * topics.
 *
 * @param {object} outletArgs - Core's: `topic`.
 */
export default class TopicListMeta extends Component {
  @service site;

  get topic() {
    return this.args.outletArgs.topic;
  }

  // The original poster leads the title instead (topic-list-op.gjs)
  get posters() {
    const opId = this.topic.posters?.[0]?.user?.id;
    return this.topic.featuredUsers.filter(
      (poster) => !poster.moreCount && poster.user?.id !== opId
    );
  }

  get moreCount() {
    return this.topic.featuredUsers.find((poster) => poster.moreCount)
      ?.moreCount;
  }

  <template>
    {{#if (and this.site.desktopView this.topic.replyCount)}}
      <div class="topic-list-meta">
        <span
          aria-label={{i18n
            "topic.reply_count_link"
            count=this.topic.replyCount
          }}
          class="topic-list-meta__count --replies"
          title={{trustHTML this.topic.bumpedAtTitle}}
        >
          {{dIcon "reply"}}
          {{dNumber this.topic.replyCount noTitle="true"}}
        </span>
        {{#if this.posters.length}}
          <span class="topic-list-meta__posters">
            {{#each this.posters as |poster|}}
              <DUserLink
                class={{poster.extraClasses}}
                @href={{poster.user.path}}
                @username={{poster.user.username}}
              >
                {{dAvatar
                  poster
                  avatarTemplatePath="user.avatar_template"
                  usernamePath="user.username"
                  namePath="user.name"
                  imageSize="tiny"
                }}
              </DUserLink>
            {{/each}}
            {{#if this.moreCount}}
              <span class="topic-list-meta__more">{{this.moreCount}}</span>
            {{/if}}
          </span>
        {{/if}}
      </div>
    {{/if}}
  </template>
}
