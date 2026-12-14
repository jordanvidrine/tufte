import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { i18n } from "discourse-i18n";
import TopicsColumn from "./topics-column";

/**
 * @component TopicSplit
 * On a topic, the topic list beside it (topics-column.gjs): the topic's own
 * page narrows to a card at the end, as wide as the cards beside the content,
 * and the list takes the rest (topic-split.scss). The list goes in the
 * content's grid, so it follows the sidebar. The topic bar switches it off
 * and on (topic-split.js).
 */
export default class TopicSplit extends Component {
  @service topicSplit;

  @tracked wrapper = null;

  // The grid is rendered after this outlet
  findWrapper = modifier(() => {
    next(() => {
      this.wrapper = document.getElementById("main-outlet-wrapper");
    });
  });

  <template>
    <span hidden {{this.findWrapper}}></span>
    {{#if this.topicSplit.active}}
      {{bodyClass "has-topic-split"}}
      {{#if this.wrapper}}
        {{#in-element this.wrapper insertBefore=null}}
          <aside
            aria-label={{i18n (themePrefix "topics_column.label")}}
            class="topic-split__list"
          >
            <TopicsColumn />
          </aside>
        {{/in-element}}
      {{/if}}
    {{/if}}
  </template>
}
