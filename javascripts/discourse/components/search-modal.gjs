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
 * Core's search field and results in a quick palette modal, opened from the
 * search icons (search-button.gjs) and core's search shortcut.
 *
 * @param {Function} closeModal
 */
export default class SearchModal extends Component {
  @service router;

  constructor() {
    super(...arguments);
    // Choosing a result closes through `onClose`; this covers other navigation.
    this.router.on("routeDidChange", this._close);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off("routeDidChange", this._close);
  }

  @bind
  _close() {
    this.args.closeModal();
  }

  <template>
    <DModal
      class="search-modal --quick-palette"
      @closeModal={{@closeModal}}
      @hideHeader={{true}}
      @title="search.title"
    >
      {{! The search service only arrow-keys through results inside a
          `.search-menu`. The stylesheet flattens SearchMenu into this grid. }}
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
