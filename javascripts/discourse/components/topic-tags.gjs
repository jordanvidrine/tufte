import Component from "@glimmer/component";
import { cached } from "@glimmer/tracking";
import { trustHTML } from "@ember/template";
import DMenu from "discourse/float-kit/components/d-menu";
import renderTags from "discourse/lib/render-tags";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

/**
 * @component TopicTags
 * A topic's tags as a tag icon, the first tag's name and "+N" for the
 * rest, which opens them as a list. In place of core's list in topic list rows (through its
 * tags wrapper outlet) and in the topic's bar; the tags are core's
 * renderer's, so plugins' items (addTagsHtmlCallback) are among them.
 *
 * @param {object} outletArgs - `topic`, or a bookmarked one's `bookmark`, and
 *   in lists core's `tagsForUser`.
 */
export default class TopicTags extends Component {
  /** The rendered items: the first, and the rest wrapped as core's list. */
  @cached
  get parts() {
    const { topic, bookmark, tagsForUser } = this.args.outletArgs;
    const list = document.createElement("template");
    list.innerHTML =
      renderTags(topic ?? bookmark, { mode: "list", tagsForUser }) ?? "";

    const [first, ...rest] = list.content.querySelectorAll(".discourse-tag");
    if (!first) {
      return null;
    }

    return {
      first: first.outerHTML,
      rest: rest.length
        ? `<div class="discourse-tags">${rest
            .map((tag) => tag.outerHTML)
            .join("")}</div>`
        : null,
      restCount: rest.length ? `+${rest.length}` : null,
    };
  }

  <template>
    {{#if this.parts}}
      <span class="topic-tags">
        {{dIcon "tag" class="topic-tags__icon"}}
        <span class="discourse-tags">{{trustHTML this.parts.first}}</span>
        {{#if this.parts.rest}}
          <DMenu
            @identifier="topic-tags"
            @label={{this.parts.restCount}}
            @modalForMobile={{true}}
            @title={{i18n (themePrefix "topic_breadcrumb.tags")}}
            @triggerClass="btn-transparent btn-small topic-tags__more"
          >
            <:content>
              <div class="topic-tags__list">
                {{trustHTML this.parts.rest}}
              </div>
            </:content>
          </DMenu>
        {{/if}}
      </span>
    {{/if}}
  </template>
}
