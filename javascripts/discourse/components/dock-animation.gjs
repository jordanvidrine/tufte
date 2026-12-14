import Component from "@glimmer/component";
import { cancel, later, next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";

// Core's sidebar animation time (--d-sidebar-animation-time)
const DURATION = 250;

/**
 * @component DockAnimation
 * Lets the content ease to its new width as cards dock and undock, and marks
 * the page while one docks so it slides in (app-frame.scss), as core does for
 * the sidebar. Neither happens on the first render, so a card already docked
 * doesn't animate on page load. A card replacing another doesn't slide; it
 * swaps in place.
 */
export default class DockAnimation extends Component {
  @service chatDock;
  @service composerDock;
  @service notificationsDock;
  @service topicsDock;

  animate = modifier((element, [state]) => {
    if (this.#state === null) {
      // Opening the composer measures the page before a class set here would
      // land, so the content's transition is on from the start
      next(() => document.body.classList.add("dock-transitions"));
    } else if (this.#state !== state && !this.#open(this.#state)) {
      // Opening the column; a card taking another's place just swaps in
      cancel(this.#timer);
      document.body.classList.add("dock-animate");
      this.#timer = later(
        () => document.body.classList.remove("dock-animate"),
        DURATION
      );
    }
    this.#state = state;
  });
  #state = null;
  #timer = null;

  willDestroy() {
    super.willDestroy(...arguments);
    cancel(this.#timer);
    document.body.classList.remove("dock-animate", "dock-transitions");
  }

  #open(state) {
    return state.includes("true");
  }

  get state() {
    return [
      this.composerDock.docked,
      this.chatDock.docked,
      this.notificationsDock.docked,
      this.topicsDock.docked,
    ].join(":");
  }

  <template>
    <span hidden {{this.animate this.state}}></span>
  </template>
}
