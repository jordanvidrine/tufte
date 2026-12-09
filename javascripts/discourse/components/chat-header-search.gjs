import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import optionalService from "discourse/lib/optional-service";
import { isAppFrame } from "../lib/app-frame";
import { watchElement } from "../lib/watch-element";
import SearchButton from "./search-button";

/**
 * @component ChatHeaderSearch
 * On full-page chat, puts the forum search at the end of the chat header's
 * actions, in place of the sidebar header's.
 */
export default class ChatHeaderSearch extends Component {
  @optionalService chatStateManager;

  @tracked actions = null;

  watchHeader = modifier(() => {
    const outlet = document.getElementById("main-outlet");
    return watchElement(
      outlet,
      () =>
        outlet.querySelector(
          "#main-chat-outlet > .c-routes > .c-navbar-container .c-navbar__actions"
        ),
      (actions) => (this.actions = actions)
    );
  });

  get active() {
    return (
      this.chatStateManager?.isFullPageActive && isAppFrame(getOwner(this))
    );
  }

  <template>
    {{#if this.active}}
      <span hidden {{this.watchHeader}}></span>

      {{#if this.actions}}
        {{bodyClass "has-chat-header-search"}}
        {{#in-element this.actions insertBefore=null}}
          <SearchButton class="btn-transparent no-text chat-header-search" />
        {{/in-element}}
      {{/if}}
    {{/if}}
  </template>
}
