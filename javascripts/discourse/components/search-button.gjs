import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SearchModal, { SEARCH_INPUT_ID } from "./search-modal";

/**
 * @component SearchButton
 * A search icon that opens core's search in a modal (search-modal.gjs),
 * also on core's search shortcut (/). Core's header, which otherwise answers
 * the shortcut, is hidden in the app frame. Several may be rendered at once
 * (the sidebar header's, the list or topic bar's); only one on screen
 * answers it.
 *
 * @param {string} [triggerClass] - classes for the button
 */
export default class SearchButton extends Component {
  @service appEvents;
  @service currentUser;
  @service modal;
  @service search;
  @service site;
  @service siteSettings;

  /** @type {HTMLElement | null} */
  button = null;

  registerButton = modifier((element) => {
    this.button = element;
    return () => (this.button = null);
  });

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this.onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this.onKeyboardTrigger);
    });
  }

  // Same conditions as core's header search.
  get show() {
    return (
      this.site.can_search &&
      (!this.siteSettings.login_required || this.currentUser)
    );
  }

  // Left alone while this icon isn't on screen (hidden on this page, the
  // mobile slide-in, a collapsed sidebar), where another icon or core's
  // header search is the one.
  @bind
  onKeyboardTrigger({ type, event }) {
    if (type !== "search" || !this.button?.offsetParent) {
      return;
    }

    event?.preventDefault();

    if (document.getElementById(SEARCH_INPUT_ID)) {
      this.search.focusSearchInput();
    } else {
      this.open();
    }
  }

  @action
  open() {
    this.modal.show(SearchModal);
  }

  <template>
    {{#if this.show}}
      <DButton
        @action={{this.open}}
        @icon="magnifying-glass"
        @translatedTitle={{i18n (themePrefix "sidebar_header.search")}}
        class={{@triggerClass}}
        {{this.registerButton}}
      />
    {{/if}}
  </template>
}
