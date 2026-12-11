import Component from "@glimmer/component";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";

/**
 * @component ChatDock
 * Marks the page while the chat drawer is docked, for app-frame.scss. Only
 * one card docks at a time, so expanding chat minimizes a docked composer
 * and closes the notifications column.
 */
export default class ChatDock extends Component {
  @service chatDock;
  @service composer;
  @service composerDock;
  @service notificationsDock;

  claimDock = modifier(() => {
    this.chatDock.displaced = false;
    next(() => {
      if (this.composerDock.docked) {
        this.composer.shrink();
      }
      this.notificationsDock.close();
    });
  });

  <template>
    {{#if this.chatDock.wanted}}
      <span hidden {{this.claimDock}}></span>
    {{/if}}
    {{#if this.chatDock.docked}}
      {{bodyClass "has-docked-chat"}}
    {{/if}}
  </template>
}
