import Component from "@glimmer/component";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";

/**
 * @component DockClaims
 * Tells the dock manager (dock-manager.js) when a card starts wanting the
 * column, however it was opened: from the rail, or by core, as a reply or
 * a chat link opens one.
 */
export default class DockClaims extends Component {
  @service dockManager;

  // After the render that docked the card, as claiming changes other cards
  claimOnArrival = modifier((element, [card]) => {
    next(() => this.dockManager.claim(card));
  });

  <template>
    {{#each this.dockManager.claimants as |card|}}
      <span hidden {{this.claimOnArrival card}}></span>
    {{/each}}
  </template>
}
