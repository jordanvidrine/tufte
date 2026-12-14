import Component from "@glimmer/component";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { slideOut, watchCard } from "../lib/dock-ghost";

/**
 * @component ChatDock
 * Marks the page while the chat drawer is docked, for app-frame.scss. Only
 * one card docks at a time, so expanding chat minimizes a docked composer
 * and closes the other columns.
 */
export default class ChatDock extends Component {
  @service chatDock;
  @service composer;
  @service composerDock;
  @service notificationsDock;
  @service topicSplit;
  @service topicsDock;

  // A topic beside its list closes rather than taking the content's width.
  // Checked in `next`, untracked, so other cards leaving can't rerun this.
  claimDock = modifier(() => {
    this.chatDock.displaced = false;
    next(() => {
      if (this.topicSplit.wasActiveBefore(this.chatDock)) {
        this.topicSplit.closeTopic();
      }
      if (this.composerDock.docked) {
        this.composer.shrink();
      }
      this.notificationsDock.close();
      this.topicsDock.close();
    });
  });

  slideOutOnLeave = modifier(() => {
    const card = watchCard(() =>
      document.querySelector(".chat-drawer-outlet-container .chat-drawer")
    );
    return () => {
      card.stop();
      slideOut(card.take(), "--dock-column-width");
    };
  });

  <template>
    {{#if this.chatDock.wanted}}
      <span hidden {{this.claimDock}}></span>
    {{/if}}
    {{#if this.chatDock.docked}}
      {{bodyClass "has-docked-chat"}}
      <span hidden {{this.slideOutOnLeave}}></span>
    {{/if}}
  </template>
}
