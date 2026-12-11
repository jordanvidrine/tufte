import Component from "@glimmer/component";
import { service } from "@ember/service";
import { and } from "discourse/truth-helpers";
import DUserLink from "discourse/ui-kit/d-user-link";
import dAvatar from "discourse/ui-kit/helpers/d-avatar";

/**
 * @component TopicListOp
 * On desktop, the original poster's avatar in front of a topic's title.
 * Core lists a topic's posters with the original poster first.
 *
 * @param {object} outletArgs - Core's: `topic`.
 */
export default class TopicListOp extends Component {
  @service site;

  get op() {
    return this.args.outletArgs.topic.posters?.[0];
  }

  <template>
    {{#if (and this.site.desktopView this.op.user)}}
      <DUserLink
        class="topic-list-op"
        @href={{this.op.user.path}}
        @username={{this.op.user.username}}
      >
        {{dAvatar
          this.op
          avatarTemplatePath="user.avatar_template"
          usernamePath="user.username"
          namePath="user.name"
          imageSize="small"
        }}
      </DUserLink>
    {{/if}}
  </template>
}
