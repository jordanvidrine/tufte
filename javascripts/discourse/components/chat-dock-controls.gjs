import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { and } from "discourse/truth-helpers";
import { watchElement } from "../lib/watch-element";
import DockToggle from "./dock-toggle";

/**
 * @component ChatDockControls
 * The chat drawer's dock toggle.
 *
 * The toggle goes into whichever drawer header is showing, ahead of its
 * collapse button.
 */
export default class ChatDockControls extends Component {
  @service chatDock;
  @service chatStateManager;

  @tracked actions = null;
  @tracked anchor = null;

  watchHeader = modifier((element) => {
    const container = element.closest(".chat-drawer-container");
    return watchElement(
      container,
      () =>
        container.querySelector(
          ".c-navbar__actions > .c-navbar__toggle-drawer-button"
        ),
      (button) => {
        this.anchor = button;
        this.actions = button?.parentElement ?? null;
      }
    );
  });

  <template>
    <span hidden {{this.watchHeader}}></span>

    {{! The collapsed bar has no room for it, and docks nothing }}
    {{#if (and this.chatDock.available this.chatStateManager.isDrawerExpanded)}}
      {{#if this.actions}}
        {{#in-element this.actions insertBefore=this.anchor}}
          <DockToggle
            class="no-text"
            @preference={{this.chatDock.preference}}
          />
        {{/in-element}}
      {{/if}}
    {{/if}}
  </template>
}
