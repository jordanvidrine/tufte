import Component from "@glimmer/component";
import { getOwner } from "@ember/owner";
import bodyClass from "discourse/helpers/body-class";
import { isAppFrame } from "../lib/app-frame";
import SearchButton from "./search-button";

/**
 * @component ListSearchButton
 * Search beside a list's New topic button, only in the app frame: elsewhere
 * core's header has its own search. The sidebar header's search steps aside
 * for it, and for the topic bar's.
 */
export default class ListSearchButton extends Component {
  get show() {
    return isAppFrame(getOwner(this));
  }

  <template>
    {{#if this.show}}
      {{bodyClass "has-bar-search"}}
      <SearchButton class="btn-default list-search-button" />
    {{/if}}
  </template>
}
