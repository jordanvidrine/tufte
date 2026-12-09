import Component from "@glimmer/component";
import { service } from "@ember/service";
import SearchMenu from "discourse/components/search-menu";
import { bind } from "discourse/lib/decorators";
import DModal from "discourse/ui-kit/d-modal";
import dIcon from "discourse/ui-kit/helpers/d-icon";

/** The search input's id, which the search service is pointed at. */
export const SEARCH_INPUT_ID = "search-modal-input";

/**
 * @component SearchModal
 * Core's search field and its results (recent searches, suggestions, and
 * results as you type) in a quick palette modal, like chat's: pinned near
 * the top of the window over a dimmed page, the results flowing under the
 * field rather than in a dropdown of their own. Opened from the search
 * icons (search-button.gjs) and core's search shortcut (/).
 *
 * @param {Function} closeModal
 */
export default class SearchModal extends Component {
  @service router;

  constructor() {
    super(...arguments);
    // Choosing a result closes the modal through `onClose`; this covers any
    // other navigation while it is open.
    this.router.on("routeDidChange", this.close);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off("routeDidChange", this.close);
  }

  @bind
  close() {
    this.args.closeModal();
  }

  <template>
    <DModal
      class="search-modal --quick-palette"
      @closeModal={{@closeModal}}
      @hideHeader={{true}}
      @title="search.title"
    >
      {{! Core's component renders its own block with the field and the
          results; the stylesheet flattens it so these all share one grid.
          The search service only walks the arrow keys through results that
          sit inside a `.search-menu`, so the wrapper carries that class. }}
      <div class="search-modal__menu search-menu">
        {{dIcon "magnifying-glass" class="search-modal__icon"}}

        <SearchMenu
          @autofocusInput={{true}}
          @inlineResults={{true}}
          @location="header"
          @onClose={{@closeModal}}
          @searchInputId={{SEARCH_INPUT_ID}}
        />
      </div>
    </DModal>
  </template>
}
