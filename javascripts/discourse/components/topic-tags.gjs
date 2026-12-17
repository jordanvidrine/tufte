import Component from "@glimmer/component";
import { trustHTML } from "@ember/template";
import renderTags from "discourse/lib/render-tags";
import dIcon from "discourse/ui-kit/helpers/d-icon";

/**
 * @component TopicTags
 * A topic's tags after a tag icon, as names rather than pills. In place of
 * core's list in topic list rows (through its tags wrapper outlet) and in
 * the topic's bar. The tags are core's renderer's, so plugins' items
 * (addTagsHtmlCallback) are among them.
 *
 * @param {object} outletArgs - `topic`, or a bookmarked one's `bookmark`, and
 *   in lists core's `tagsForUser`.
 * @param {boolean} [inTopic] - On the topic's own page, where all its tags
 *   show: lists leave out those its title already names.
 */
export default class TopicTags extends Component {
  // Not for plugins' items alone, which bring their own icons
  get hasTags() {
    const { topic, bookmark } = this.args.outletArgs;
    if (topic) {
      return !!(this.args.inTopic ? topic.tags : topic.visibleListTags)?.length;
    }
    return !!bookmark?.tags?.length;
  }

  get html() {
    const { topic, bookmark, tagsForUser } = this.args.outletArgs;
    return renderTags(topic ?? bookmark, {
      mode: this.args.inTopic ? null : "list",
      tagsForUser,
    });
  }

  <template>
    {{#if this.html}}
      <span class="topic-tags">
        {{#if this.hasTags}}
          {{dIcon "tag" class="topic-tags__icon"}}
        {{/if}}
        {{trustHTML this.html}}
      </span>
    {{/if}}
  </template>
}
