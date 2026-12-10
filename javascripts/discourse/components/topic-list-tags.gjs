import Component from "@glimmer/component";
import { cached } from "@glimmer/tracking";
import { trustHTML } from "@ember/template";
import DMenu from "discourse/float-kit/components/d-menu";
import renderTags from "discourse/lib/render-tags";
import { i18n } from "discourse-i18n";

/**
 * @component TopicListTags
 * A topic list row's first tag, then a tag icon with the count of the rest,
 * opening them as a list. In place of core's list, through its tags wrapper
 * outlet; the tags are core's renderer's, so plugins' items
 * (addTagsHtmlCallback) are among them.
 *
 * @param {object} outletArgs - Core's: `topic` and `tagsForUser`.
 */
export default class TopicListTags extends Component {
  /** The rendered items: the first, and the rest wrapped as core's list. */
  @cached
  get parts() {
    const { topic, tagsForUser } = this.args.outletArgs;
    const list = document.createElement("template");
    list.innerHTML = renderTags(topic, { mode: "list", tagsForUser }) ?? "";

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
      restCount: rest.length ? String(rest.length) : null,
    };
  }

  <template>
    {{#if this.parts}}
      <span class="topic-list-tags">
        <span class="discourse-tags">{{trustHTML this.parts.first}}</span>
        {{#if this.parts.rest}}
          <DMenu
            @icon="tag"
            @identifier="topic-list-tags"
            @label={{this.parts.restCount}}
            @modalForMobile={{true}}
            @title={{i18n (themePrefix "topic_breadcrumb.tags")}}
            @triggerClass="btn-transparent btn-small topic-list-tags__more"
          >
            <:content>
              <div class="topic-list-tags__list">
                {{trustHTML this.parts.rest}}
              </div>
            </:content>
          </DMenu>
        {{/if}}
      </span>
    {{/if}}
  </template>
}
