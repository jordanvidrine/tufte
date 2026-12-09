import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SearchPopover, { SEARCH_INPUT_ID } from "./search-popover";

const MENU_ID = "tufte-search";

/**
 * @component SearchButton
 * A search icon that opens core's search panel under itself
 * (search-popover.gjs), and answers core's search shortcut in place of core's
 * header. Several may render at once; only the one on screen answers the
 * shortcut.
 *
 * @param {string} [placement] The panel's side of the icon; defaults to
 *   bottom-end.
 */
export default class SearchButton extends Component {
  @service appEvents;
  @service currentUser;
  @service menu;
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
      this.menu.close(MENU_ID);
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
  toggle() {
    if (this.menu.getByIdentifier(MENU_ID)) {
      this.menu.close(MENU_ID);
      return;
    }

    this.menu.show(this.#button, {
      identifier: MENU_ID,
      component: SearchPopover,
      placement: this.args.placement ?? "bottom-end",
      // The panel sets its own width; the menu's default cap is narrower.
      maxWidth: "none",
      modalForMobile: true,
    });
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
      this.toggle();
    }
  }

  <template>
    {{#if this.show}}
      <DButton
        ...attributes
        @action={{this.toggle}}
        @icon="magnifying-glass"
        @translatedTitle={{i18n (themePrefix "sidebar_header.search")}}
        {{this.registerButton}}
      />
    {{/if}}
  </template>
}
