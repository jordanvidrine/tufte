import Component from "@glimmer/component";
import { getOwner } from "@ember/owner";
import { isAppFrame } from "../lib/app-frame";
import SearchButton from "./search-button";

/**
 * @component ListSearchButton
 * Search beside the New topic button in a list's controls, which the list
 * bar shows at its right end. Only in the app frame: elsewhere core's header
 * has its own search.
 */
export default class ListSearchButton extends Component {
  get show() {
    return isAppFrame(getOwner(this));
  }

  <template>
    {{#if this.show}}
      <SearchButton @triggerClass="btn-default list-search-button" />
    {{/if}}
  </template>
}
