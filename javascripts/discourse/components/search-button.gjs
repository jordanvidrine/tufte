import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SearchPopover, { SEARCH_INPUT_ID } from "./search-popover";

const MENU_ID = "tufte-search";

/**
 * Whether the current visitor may search, as for core's header search.
 *
 * @param {import("@ember/owner").default} owner
 * @returns {boolean}
 */
export function canSearch(owner) {
  const site = owner.lookup("service:site");
  const siteSettings = owner.lookup("service:site-settings");
  const currentUser = owner.lookup("service:current-user");
  return site.can_search && (!siteSettings.login_required || !!currentUser);
}

/**
 * The point near the top of the page that search opens under in the app
 * frame (search-shortcut.gjs), if it is rendered.
 *
 * @returns {HTMLElement | null}
 */
export function centredSearchAnchor() {
  return document.querySelector(".search-shortcut-anchor");
}

/**
 * Opens core's search panel in a menu under `anchor`, or closes it if open.
 *
 * @param {object} menu - Core's menu service.
 * @param {HTMLElement} anchor
 * @param {string} placement
 */
export function toggleSearchMenu(menu, anchor, placement) {
  if (menu.getByIdentifier(MENU_ID)) {
    menu.close(MENU_ID);
    return;
  }

  menu.show(anchor, {
    identifier: MENU_ID,
    component: SearchPopover,
    placement,
    // Fixed: absolute content starts at the top of the page, and core
    // focuses its input before it is placed, scrolling there
    strategy: "fixed",
    // The panel sets its own width; the menu's default cap is narrower.
    maxWidth: "none",
    modalForMobile: true,
  });
}

/**
 * @component SearchButton
 * A search icon that opens core's search panel (search-popover.gjs): centred
 * near the top of the page in the app frame, where search-shortcut.gjs also
 * answers core's search shortcut, and under itself elsewhere. Outside the
 * app frame it answers the shortcut in place of core's header; several may
 * render at once, and only the one on screen answers.
 *
 * @param {string} [placement] The panel's side of the icon; defaults to
 *   bottom-end.
 */
export default class SearchButton extends Component {
  @service appEvents;
  @service menu;
  @service search;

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

  get show() {
    return canSearch(getOwner(this));
  }

  @action
  toggle() {
    const centred = centredSearchAnchor();
    toggleSearchMenu(
      this.menu,
      centred ?? this.#button,
      centred ? "bottom" : this.args.placement ?? "bottom-end"
    );
  }

  // While this icon is off screen, another icon or core's header search
  // answers instead.
  @bind
  _onKeyboardTrigger({ type, event }) {
    if (
      type !== "search" ||
      !this.#button?.offsetParent ||
      centredSearchAnchor()
    ) {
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
        class="tufte-search-button"
        @action={{this.toggle}}
        @icon="magnifying-glass"
        @translatedTitle={{i18n (themePrefix "sidebar_header.search")}}
        {{this.registerButton}}
      />
    {{/if}}
  </template>
}
