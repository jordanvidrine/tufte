import Component from "@glimmer/component";
import { service } from "@ember/service";
import SearchMenu from "discourse/components/search-menu";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

/** The search input's id, which the search service is pointed at. */
export const SIDEBAR_SEARCH_INPUT_ID = "sidebar-search-input";

/**
 * @component SidebarSearch
 * The contents of the search menu opened from the sidebar's search bar:
 * core's search field and its results (recent searches, suggestions, and
 * results as you type), with the results flowing under the field rather
 * than in a dropdown of their own. Laid out like chat's channel palette: the
 * magnifier inside the field, a close button beside it, padded rows below.
 *
 * @param {Function} close - closes the menu (from the menu instance)
 */
export default class SidebarSearch extends Component {
  @service router;

  constructor() {
    super(...arguments);
    // Choosing a result closes the menu through `onClose`; this covers any
    // other navigation while it is open.
    this.router.on("routeDidChange", this.close);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off("routeDidChange", this.close);
  }

  @bind
  close() {
    this.args.close();
  }

  <template>
    <div class="sidebar-search">
      {{! Core's component renders its own block with the field and the
          results; the stylesheet flattens it so these all share one grid.
          The search service only walks the arrow keys through results that
          sit inside a `.search-menu`, so the wrapper carries that class. }}
      <div class="sidebar-search__menu search-menu">
        {{dIcon "magnifying-glass" class="sidebar-search__icon"}}

        <SearchMenu
          @autofocusInput={{true}}
          @inlineResults={{true}}
          @location="header"
          @onClose={{@close}}
          @searchInputId={{SIDEBAR_SEARCH_INPUT_ID}}
        />

        <DButton
          @action={{@close}}
          @icon="xmark"
          @translatedTitle={{i18n "close"}}
          class="btn-flat sidebar-search__close"
        />
      </div>
    </div>
  </template>
}
