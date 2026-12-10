import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { bind } from "discourse/lib/decorators";
import { isAppFrame } from "../lib/app-frame";
import {
  canSearch,
  isSearchButtonShown,
  toggleSearchMenu,
} from "./search-button";
import { SEARCH_INPUT_ID } from "./search-popover";

/**
 * @component SearchShortcut
 * In the app frame, core's search shortcut opens the search panel near the
 * top of the page wherever no bar shows a search icon (search-button.gjs):
 * core's own header, which would otherwise answer, is hidden there.
 */
export default class SearchShortcut extends Component {
  @service appEvents;
  @service menu;
  @service search;

  registerAnchor = modifier((element) => {
    this.#anchor = element;
    return () => (this.#anchor = null);
  });

  /** @type {HTMLElement | null} */
  #anchor = null;

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this._onKeyboardTrigger);
    registerDestructor(this, () =>
      this.appEvents.off("header:keyboard-trigger", this._onKeyboardTrigger)
    );
  }

  get show() {
    const owner = getOwner(this);
    return isAppFrame(owner) && canSearch(owner);
  }

  @bind
  _onKeyboardTrigger({ type, event }) {
    if (type !== "search" || !this.#anchor || isSearchButtonShown()) {
      return;
    }

    event?.preventDefault();

    if (document.getElementById(SEARCH_INPUT_ID)) {
      this.search.focusSearchInput();
    } else {
      toggleSearchMenu(this.menu, this.#anchor, "bottom");
    }
  }

  <template>
    {{#if this.show}}
      <span class="search-shortcut-anchor" {{this.registerAnchor}}></span>
    {{/if}}
  </template>
}
