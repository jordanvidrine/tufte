import Component from "@glimmer/component";
import { action } from "@ember/object";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { i18n } from "discourse-i18n";
import { slideOut } from "../lib/dock-ghost";
import TopicsColumn from "./topics-column";

/**
 * @component TopicsDock
 * A topic list in a card after the content (topics-column.gjs), to pick the
 * next topic while reading one. It stays open as its topics are followed.
 * Only one card docks at a time, so opening it puts away the others.
 */
export default class TopicsDock extends Component {
  @service chatDock;
  @service composer;
  @service composerDock;
  @service notificationsDock;
  @service topicsDock;

  slideOutOnLeave = modifier(
    (element) => () => slideOut(element.cloneNode(true), "--dock-column-width")
  );

  claimDock = modifier(() => {
    next(() => {
      if (this.composerDock.docked) {
        this.composer.shrink();
      }
      this.chatDock.putAway();
      this.notificationsDock.close();
    });
  });

  @action
  close() {
    this.topicsDock.close();
  }

  <template>
    {{#if this.topicsDock.docked}}
      {{bodyClass "has-docked-topics"}}
      <aside
        aria-label={{i18n (themePrefix "topics_dock.label")}}
        class="topics-dock"
        {{this.claimDock}}
        {{this.slideOutOnLeave}}
      >
        <TopicsColumn @onClose={{this.close}} />
      </aside>
    {{/if}}
  </template>
}
