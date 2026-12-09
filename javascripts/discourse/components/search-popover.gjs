import SearchMenu from "discourse/components/search-menu";

/** The search input's id, which the search service is pointed at. */
export const SEARCH_INPUT_ID = "search-popover-input";

/**
 * @component SearchPopover
 * Core's header search panel, shown in a menu under a search icon
 * (search-button.gjs) since the app frame hides core's header.
 *
 * @param {Function} close
 */
const SearchPopover = <template>
  <div aria-live="polite" class="search-menu glimmer-search-menu">
    <div class="menu-panel drop-down search-menu-panel search-popover">
      <SearchMenu
        @autofocusInput={{true}}
        @inlineResults={{true}}
        @location="header"
        @onClose={{@close}}
        @searchInputId={{SEARCH_INPUT_ID}}
      />
    </div>
  </div>
</template>;

export default SearchPopover;
