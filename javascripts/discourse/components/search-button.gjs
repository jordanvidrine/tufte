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
 * A search icon that opens search-modal.gjs, and answers core's search
 * shortcut in place of core's header. Several may render at once; only the
 * one on screen answers the shortcut.
 */
export default class SearchButton extends Component {
  @service appEvents;
  @service currentUser;
  @service modal;
  @service search;
  @service site;
  @service siteSettings;

  registerButton = modifier((element) => {
    this.#button = element;
    return () => (this.#button = null);
  });

  /** @type {HTMLElement | null} */
  #button = null;

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this._onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this._onKeyboardTrigger);
    });
  }

  // Same conditions as core's header search.
  get show() {
    return (
      this.site.can_search &&
      (!this.siteSettings.login_required || this.currentUser)
    );
  }

  @action
  open() {
    this.modal.show(SearchModal);
  }

  // While this icon is off screen, another icon or core's header search
  // answers instead.
  @bind
  _onKeyboardTrigger({ type, event }) {
    if (type !== "search" || !this.#button?.offsetParent) {
      return;
    }

    event?.preventDefault();

    if (document.getElementById(SEARCH_INPUT_ID)) {
      this.search.focusSearchInput();
    } else {
      this.open();
    }
  }

  <template>
    {{#if this.show}}
      <DButton
        ...attributes
        @action={{this.open}}
        @icon="magnifying-glass"
        @translatedTitle={{i18n (themePrefix "sidebar_header.search")}}
        {{this.registerButton}}
      />
    {{/if}}
  </template>
}
