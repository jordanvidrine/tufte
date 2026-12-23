import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import DiscourseURL from "discourse/lib/url";
import { isDockAvailable } from "../lib/dock-available";
import DockPreference from "../lib/dock-preference";

const SWAPPED_KEY = "tufte_topic_split_swapped";

/**
 * Whether a topic sits beside the topic list (topic-split.gjs) or takes the
 * content's full width, as chosen from the topic bar (topic-breadcrumb.gjs)
 * and kept for later visits, page loads included. A topic opened while a
 * card fills the column takes the full width until switched or left, so
 * closing the card doesn't move it. Swapped, the topic takes the content's
 * place and the list the card's, also kept for later visits. Going to chat
 * from a topic in the column opens chat in the list's place (chat-dock.js).
 * Looked up at boot (tufte.gjs), so it sees the first page load.
 */
export default class TopicSplit extends Service {
  @service chatDock;
  @service dockManager;
  @service keyValueStore;
  @service router;
  @service topicsColumn;

  @tracked fullWidth = false;

  /** The list beside the topic, once rendered (topic-split.gjs). */
  @tracked listElement = null;

  @tracked swapped = this.keyValueStore.get(SWAPPED_KEY) === "true";

  preference = new DockPreference(this.keyValueStore, "tufte_topic_split");

  // Before chat's route runs, which then opens its drawer instead of the page
  #catchChat = (transition) => {
    const name = transition.to?.name;
    if (
      (name === "chat" || name?.startsWith("chat.")) &&
      this.chatDock.opensBesideTopic(transition.to)
    ) {
      this.chatDock.claimContent();
    }
  };

  #followRoute = (transition) => {
    const toTopic = transition.to?.name?.startsWith("topic.");
    const fromTopic = transition.from?.name?.startsWith("topic.");
    if (!toTopic) {
      this.fullWidth = false;
      this.chatDock.leaveTopic();
    } else if (transition.from && !fromTopic && this.#cardDocked) {
      this.fullWidth = true;
    }
  };

  constructor() {
    super(...arguments);
    this.router.on("routeWillChange", this.#catchChat);
    this.router.on("routeDidChange", this.#followRoute);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off("routeWillChange", this.#catchChat);
    this.router.off("routeDidChange", this.#followRoute);
  }

  get #cardDocked() {
    return this.dockManager.active !== null;
  }

  get onTopic() {
    return (
      this.router.currentRouteName?.startsWith("topic.") &&
      isDockAvailable(getOwner(this))
    );
  }

  // Not beside a docked card: three columns leave the topic too narrow
  get available() {
    return this.onTopic && !this.#cardDocked;
  }

  get active() {
    return this.available && this.preference.enabled && !this.fullWidth;
  }

  /** Whether chat can take the list's place, the topic being in the column. */
  get fitsChat() {
    return this.active && !this.swapped && this.chatDock.available;
  }

  /**
   * Whether the topic was beside its list until this card docked.
   *
   * @param {import("./dock-manager").DockCard} card - The docking card.
   * @returns {boolean}
   */
  wasActiveBefore(card) {
    return (
      this.onTopic &&
      this.preference.enabled &&
      !this.fullWidth &&
      this.dockManager.requested.every((other) => other === card)
    );
  }

  /** Leaves the topic for the list or chat beside it, across the full width. */
  closeTopic() {
    if (this.chatDock.inContent) {
      this.chatDock.openFullPage();
      return;
    }
    DiscourseURL.routeTo(this.topicsColumn.url);
  }

  swap() {
    this.swapped = !this.swapped;
    this.keyValueStore.set({ key: SWAPPED_KEY, value: String(this.swapped) });
  }

  toggle() {
    // The choice kept for later is between the topic and its list
    if (this.chatDock.inContent) {
      this.fullWidth = true;
      this.chatDock.leaveTopic();
      return;
    }
    if (this.fullWidth) {
      this.fullWidth = false;
      if (this.preference.enabled) {
        return;
      }
    }
    this.preference.toggle();
  }
}
