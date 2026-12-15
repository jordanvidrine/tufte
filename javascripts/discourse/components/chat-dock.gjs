import Component from "@glimmer/component";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { slideOut, watchCard } from "../lib/dock-ghost";

/**
 * @component ChatDock
 * Marks the page while the chat drawer is docked, for app-frame.scss, and
 * slides the drawer out as it leaves. The dock manager (dock-manager.js)
 * decides which card holds the column.
 */
export default class ChatDock extends Component {
  @service chatDock;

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

  <template>
    {{#if this.chatDock.docked}}
      {{bodyClass "has-docked-chat"}}
      <span hidden {{this.slideOutOnLeave}}></span>
    {{/if}}
  </template>
}
