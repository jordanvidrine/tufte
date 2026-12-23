import Component from "@glimmer/component";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { slideOut, watchCard } from "../lib/dock-ghost";

/**
 * @component ChatDock
 * Marks the page while the chat drawer is docked, for app-frame.scss, and
 * slides the drawer out as it leaves. The dock manager (dock-manager.js)
 * decides which card holds the column. Also marks it while chat has the
 * content's place beside a topic (topic-split.js).
 */
export default class ChatDock extends Component {
  @service chatDock;
  @service topicSplit;

  // After the render that closed the drawer, as this changes what it read
  settleOnLeave = modifier(() => () => next(this.chatDock, "settle"));

  slideOutOnLeave = modifier(() => {
    const card = watchCard(
      () =>
        document.querySelector(".chat-drawer-outlet-container .chat-drawer"),
      {
        quiet: ".chat-messages-scroller, .chat-composer__input-container",
        messages: {
          scroller: ".chat-messages-scroller",
          list: ".chat-messages-container",
        },
      }
    );
    return () => {
      card.stop();
      slideOut(card.take(), "--dock-column-width");
    };
  });

  get showsInContent() {
    return this.chatDock.inContent && this.topicSplit.active;
  }

  <template>
    {{#if this.chatDock.docked}}
      {{bodyClass "has-docked-chat"}}
      <span hidden {{this.slideOutOnLeave}}></span>
    {{else if this.showsInContent}}
      {{bodyClass "has-content-chat"}}
      <span hidden {{this.settleOnLeave}}></span>
    {{/if}}
  </template>
}
