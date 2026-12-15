import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import optionalService from "discourse/lib/optional-service";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { watchElement } from "../lib/watch-element";

/**
 * @component ChatSidebarButton
 * In full-page chat, the button that moves chat into the column beside the
 * content, with the right panel icon for it in place of chat's own compress icon.
 * Where there's no room for the column, chat's own button stays.
 *
 * Added after chat's buttons, not among them: chat re-renders its header,
 * which would take nodes from inside its own along with it (dock.scss puts
 * it in place).
 */
export default class ChatSidebarButton extends Component {
  @service chatDock;
  @optionalService chatStateManager;

  @tracked navActions = null;

  watchHeader = modifier(() => {
    const container = document.getElementById("main-outlet");
    if (!container) {
      return;
    }
    return watchElement(
      container,
      () =>
        container.querySelector(
          ".full-page-chat .c-navbar__open-drawer-button"
        ),
      (button) => {
        this.navActions = button?.parentElement ?? null;
      }
    );
  });

  get show() {
    return this.chatDock.available && this.chatStateManager.isFullPageActive;
  }

  @action
  openInSidebar() {
    this.chatDock.openInColumn();
  }

  <template>
    {{#if this.show}}
      <span hidden {{this.watchHeader}}></span>
      {{#if this.navActions}}
        {{#in-element this.navActions insertBefore=null}}
          <DButton
            class="btn-transparent no-text chat-sidebar-button"
            @action={{this.openInSidebar}}
            @icon="tufte-panel-right"
            @translatedTitle={{i18n (themePrefix "chat_sidebar_button.title")}}
          />
        {{/in-element}}
      {{/if}}
    {{/if}}
  </template>
}
