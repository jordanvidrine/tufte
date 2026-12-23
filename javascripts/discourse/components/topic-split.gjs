import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { registerDestructor } from "@ember/destroyable";
import { cancel, next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { i18n } from "discourse-i18n";
import { slideOutAfterRender } from "../lib/dock-ghost";
import TopicsColumn from "./topics-column";

function isTopic(routeInfo) {
  return !!routeInfo?.name?.startsWith("topic.");
}

/**
 * @component TopicSplit
 * On a topic, the topic list beside it (topics-column.gjs): the topic's own
 * page narrows to a card at the end, as wide as the cards beside the content,
 * and the list takes the rest (topic-split.scss). The list goes in the
 * content's grid, so it follows the sidebar. The topic bar switches it off
 * and on (topic-split.js), and swaps the two. Closed to a list, the topic
 * slides out as the cards beside the content do, unless swapped: it then
 * sits where the list takes over. Chat can take the list's place
 * (chat-dock.js), and comes back to it after the composer.
 */
export default class TopicSplit extends Component {
  @service chatDock;
  @service router;
  @service topicSplit;

  @tracked wrapper = null;

  // The grid is rendered after this outlet
  findWrapper = modifier(() => {
    next(() => {
      this.wrapper = document.getElementById("main-outlet-wrapper");
    });
  });

  // For its resize handle (frame-gutters.gjs), which comes before it
  registerList = modifier((element) => {
    this.topicSplit.listElement = element;
    return () => {
      if (this.topicSplit.listElement === element) {
        this.topicSplit.listElement = null;
      }
    };
  });

  // After the render that freed the column, as opening chat changes it
  bringChatBack = modifier(() => {
    const timer = next(this.chatDock, "returnBesideTopic");
    return () => cancel(timer);
  });

  #leaving = null;

  // Taken before the list replaces the topic, to slide out once it has
  #onRouteWillChange = (transition) => {
    this.#leaving =
      this.topicSplit.active &&
      !this.topicSplit.swapped &&
      !isTopic(transition.to)
        ? this.#copyTopic()
        : null;
  };

  // Before the render, so the topic never goes missing as the list replaces it
  #onRouteDidChange = (transition) => {
    if (this.#leaving && !isTopic(transition.to)) {
      slideOutAfterRender(this.#leaving, "--dock-column-width");
    }
    this.#leaving = null;
  };

  constructor() {
    super(...arguments);
    this.router.on("routeWillChange", this.#onRouteWillChange);
    this.router.on("routeDidChange", this.#onRouteDidChange);
    registerDestructor(this, () => {
      this.router.off("routeWillChange", this.#onRouteWillChange);
      this.router.off("routeDidChange", this.#onRouteDidChange);
    });
  }

  // The card as it shows: scrolled to where it was read, its bar at the top
  #copyTopic() {
    const outlet = document.getElementById("main-outlet");
    const list = document.querySelector(".topic-split__list");
    if (!outlet || !list) {
      return null;
    }

    const copy = outlet.cloneNode(true);
    const offset =
      outlet.getBoundingClientRect().top - list.getBoundingClientRect().top;
    copy.style.marginTop = `${offset}px`;

    const frame = document.createElement("div");
    frame.append(copy);

    // Its own would stick a little lower in the copy, which scrolls nowhere
    const ownBar = copy.querySelector(".topic-breadcrumb");
    if (ownBar) {
      const bar = ownBar.cloneNode(true);
      bar.style.cssText = "position: absolute; inset-inline: 0; top: 0;";
      ownBar.style.visibility = "hidden";
      frame.append(bar);
    }
    return frame;
  }

  <template>
    <span hidden {{this.findWrapper}}></span>
    {{#if this.topicSplit.active}}
      {{bodyClass "has-topic-split"}}
      {{#if this.topicSplit.swapped}}
        {{bodyClass "has-topic-split-swapped"}}
      {{/if}}
      {{#if this.chatDock.returnsBesideTopic}}
        <span hidden {{this.bringChatBack}}></span>
      {{else if this.chatDock.inContent}}
        {{! Chat has the list's place }}
      {{else if this.wrapper}}
        {{#in-element this.wrapper insertBefore=null}}
          <aside
            aria-label={{i18n (themePrefix "topics_column.label")}}
            class="topic-split__list"
            {{this.registerList}}
          >
            <TopicsColumn />
          </aside>
        {{/in-element}}
      {{/if}}
    {{/if}}
  </template>
}
