import Component from "@glimmer/component";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";

/**
 * @component ComposerDock
 * Marks the page while the composer is docked, for app-frame.scss. Only one
 * card docks at a time, so docking the composer closes a docked chat and
 * the notifications column.
 * While a post saves, the card keeps showing what was written.
 */
export default class ComposerDock extends Component {
  @service chatDock;
  @service composerDock;
  @service notificationsDock;

  // Core's saving bar stays in the card, read out but not shown
  showSnapshot = modifier((element, [snapshot]) => {
    document.getElementById("reply-control")?.append(snapshot);
    return () => snapshot.remove();
  });

  claimDock = modifier(() => {
    next(() => {
      this.chatDock.putAway();
      this.notificationsDock.close();
    });
  });

  <template>
    {{#if this.composerDock.docked}}
      {{bodyClass "has-docked-composer"}}
      <span hidden {{this.claimDock}}></span>
    {{/if}}
    {{#if this.composerDock.savingSnapshot}}
      {{bodyClass "has-docked-composer-saving"}}
      <span
        hidden
        {{this.showSnapshot this.composerDock.savingSnapshot}}
      ></span>
    {{/if}}
  </template>
}
