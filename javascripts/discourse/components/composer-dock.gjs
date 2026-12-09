import Component from "@glimmer/component";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import optionalService from "discourse/lib/optional-service";

/**
 * @component ComposerDock
 * Marks the page while the composer is docked, for app-frame.scss. Only one
 * card docks at a time, so docking the composer collapses a docked chat.
 */
export default class ComposerDock extends Component {
  @service chatDock;
  @service composerDock;
  @optionalService chat;

  claimDock = modifier(() => {
    next(() => {
      if (this.chatDock.wanted) {
        this.chat.toggleDrawer();
      }
    });
  });

  <template>
    {{#if this.composerDock.docked}}
      {{bodyClass "has-docked-composer"}}
      <span hidden {{this.claimDock}}></span>
    {{/if}}
  </template>
}
