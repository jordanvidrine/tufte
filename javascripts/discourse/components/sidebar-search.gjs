import Component from "@glimmer/component";
import { service } from "@ember/service";
import SearchMenu from "discourse/components/search-menu";
import { bind } from "discourse/lib/decorators";

/** The search input's id, which the search service is pointed at. */
export const SIDEBAR_SEARCH_INPUT_ID = "sidebar-search-input";

/**
 * @component SidebarSearch
 * The contents of the search menu opened from the sidebar's search bar:
 * core's search field and its results (recent searches, suggestions, and
 * results as you type), with the results flowing under the field rather
 * than in a dropdown of their own. Wrapped in the markup of core's header
 * search so its styles apply.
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
    <div class="sidebar-search floating-search-input-wrapper">
      <div class="floating-search-input">
        <div class="search-banner">
          <div class="search-banner-inner wrap">
            <div class="search-menu">
              <SearchMenu
                @autofocusInput={{true}}
                @inlineResults={{true}}
                @location="header"
                @onClose={{@close}}
                @searchInputId={{SIDEBAR_SEARCH_INPUT_ID}}
              />
            </div>
          </div>
        </div>
      </div>
    </div>
  </template>
}
