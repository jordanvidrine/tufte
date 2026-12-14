import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import DiscourseURL from "discourse/lib/url";
import { isDockAvailable } from "../lib/dock-available";
import DockPreference from "../lib/dock-preference";
import { writeListFilter } from "../lib/list-filter";

/**
 * Whether a topic sits beside the topic list (topic-split.gjs) or takes the
 * content's full width, as chosen from the topic bar (topic-breadcrumb.gjs).
 * A topic opened from a link, or while a card fills the column, takes the
 * full width until switched or left, so closing the card doesn't move it.
 * Looked up at boot (basic.gjs), so it sees the first page load.
 */
export default class TopicSplit extends Service {
  @service chatDock;
  @service composerDock;
  @service keyValueStore;
  @service notificationsDock;
  @service router;
  @service topicsDock;

  @tracked fullWidth = false;

  preference = new DockPreference(this.keyValueStore, "tufte_topic_split");

  #followRoute = (transition) => {
    const toTopic = transition.to?.name?.startsWith("topic.");
    const fromTopic = transition.from?.name?.startsWith("topic.");
    if (!toTopic) {
      this.fullWidth = false;
    } else if (!transition.from || (!fromTopic && this.#cardDocked)) {
      this.fullWidth = true;
    }
  };

  constructor() {
    super(...arguments);
    this.router.on("routeDidChange", this.#followRoute);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off("routeDidChange", this.#followRoute);
  }

  get #cards() {
    return [
      this.composerDock,
      this.chatDock,
      this.notificationsDock,
      this.topicsDock,
    ];
  }

  get #cardDocked() {
    return this.#cards.some((card) => card.docked);
  }

  get #onTopic() {
    return (
      this.router.currentRouteName?.startsWith("topic.") &&
      isDockAvailable(getOwner(this))
    );
  }

  // Not beside a docked card: three columns leave the topic too narrow
  get available() {
    return this.#onTopic && !this.#cardDocked;
  }

  get active() {
    return this.available && this.preference.enabled && !this.fullWidth;
  }

  /**
   * Whether the topic was beside its list until this card docked.
   *
   * @param {object} card - The docking card's service.
   * @returns {boolean}
   */
  wasActiveBefore(card) {
    return (
      this.#onTopic &&
      this.preference.enabled &&
      !this.fullWidth &&
      !this.#cards.some((other) => other !== card && other.docked)
    );
  }

  /** Leaves the topic for the list beside it, across the full width. */
  closeTopic() {
    const state = this.topicsDock.state;
    const path = `/${writeListFilter(state)}`;
    DiscourseURL.routeTo(
      state.subset ? `${path}?subset=${state.subset}` : path
    );
  }

  toggle() {
    if (this.fullWidth) {
      this.fullWidth = false;
      if (this.preference.enabled) {
        return;
      }
    }
    this.preference.toggle();
  }
}
