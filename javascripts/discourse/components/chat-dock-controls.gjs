import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { bind } from "discourse/lib/decorators";
import { and } from "discourse/truth-helpers";
import { i18n } from "discourse-i18n";
import { watchElement } from "../lib/watch-element";
import DockResizer from "./dock-resizer";
import DockToggle from "./dock-toggle";

/**
 * @component ChatDockControls
 * The chat drawer's dock toggle and its card's resize edge.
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

  @bind
  drawer() {
    return document.querySelector(".chat-drawer-outlet-container");
  }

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

    {{#if this.chatDock.docked}}
      <DockResizer
        @label={{i18n (themePrefix "chat_dock.resize")}}
        @measure={{this.drawer}}
        @preference={{this.chatDock.preference}}
      />
    {{/if}}
  </template>
}
