import Component from "@glimmer/component";
import { cancel, next } from "@ember/runloop";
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

  // After the render that docked the card, as claiming changes other cards,
  // and only if it still wants the column by then
  claimOnArrival = modifier((element, [card]) => {
    const timer = next(() => {
      if (this.dockManager.requested.includes(card)) {
        this.dockManager.claim(card);
      }
    });
    return () => cancel(timer);
  });

  <template>
    {{#each this.dockManager.requested as |card|}}
      <span hidden {{this.claimOnArrival card}}></span>
    {{/each}}
  </template>
}
