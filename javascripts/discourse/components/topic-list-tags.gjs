import Component from "@glimmer/component";
import { trustHTML } from "@ember/template";
import DMenu from "discourse/float-kit/components/d-menu";
import renderTags from "discourse/lib/render-tags";
import { i18n } from "discourse-i18n";

/**
 * @component TopicListTags
 * A topic list row's tags as a tag icon with their count, opening them as a
 * list. In place of core's list, through its tags wrapper outlet; the list is
 * core's renderer, so plugins' items (addTagsHtmlCallback) show in it too.
 *
 * @param {object} outletArgs - Core's: `topic` and `tagsForUser`.
 */
export default class TopicListTags extends Component {
  // What the list shows, plugins' items included, so the count matches it
  get countLabel() {
    const list = document.createElement("template");
    list.innerHTML = this.tagsHtml;
    const count = list.content.querySelectorAll(".discourse-tag").length;
    return count ? String(count) : null;
  }

  get tagsHtml() {
    const { topic, tagsForUser } = this.args.outletArgs;
    return renderTags(topic, { mode: "list", tagsForUser });
  }

  <template>
    {{#if this.tagsHtml}}
      <DMenu
        @icon="tag"
        @identifier="topic-list-tags"
        @label={{this.countLabel}}
        @modalForMobile={{true}}
        @title={{i18n (themePrefix "topic_breadcrumb.tags")}}
        @triggerClass="btn-transparent btn-small topic-list-tags"
      >
        <:content>
          <div class="topic-list-tags__list">
            {{trustHTML this.tagsHtml}}
          </div>
        </:content>
      </DMenu>
    {{/if}}
  </template>
}
