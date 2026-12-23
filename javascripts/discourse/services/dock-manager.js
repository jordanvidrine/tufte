import Service, { service } from "@ember/service";

/** @typedef {"composer" | "chat" | "activity"} DockCard */

/**
 * The one card in the column beside the content, and what happens to the
 * others when one docks. Cards dock through their own services; the
 * watcher (dock-claims.gjs) reports each that just docked to `claim`.
 */
export default class DockManager extends Service {
  @service chatDock;
  @service composerDock;
  @service activityDock;
  @service topicSplit;

  /**
   * The one card shown in the column: the cards render from this alone. A
   * composer saving its post keeps it; another card waits until the next
   * claim, or the save, settles which.
   *
   * @returns {DockCard | null}
   */
  get active() {
    if (this.composerDock.docked) {
      return "composer";
    }
    if (this.chatDock.wanted) {
      return "chat";
    }
    if (this.activityDock.requested) {
      return "activity";
    }
    return null;
  }

  /**
   * The cards that want the column, shown or waiting.
   *
   * @returns {DockCard[]}
   */
  get requested() {
    return [
      this.composerDock.docked && "composer",
      this.chatDock.wanted && "chat",
      this.activityDock.requested && "activity",
    ].filter(Boolean);
  }

  /** @returns {DockCard[]} */
  get pending() {
    return this.requested.filter((card) => card !== this.active);
  }

  /**
   * Closes the cards still waiting for the column, as after a save that
   * kept the composer: the card asked for during it doesn't open later.
   */
  cancelPending() {
    const pending = this.pending;
    if (pending.includes("chat")) {
      this.chatDock.close();
    }
    if (pending.includes("activity")) {
      this.activityDock.close();
    }
  }

  /**
   * Gives the column to a card that just docked: the others leave it, and
   * a topic beside its list closes rather than squeezing between them. A
   * composer saving its post keeps the column until it closes, and the
   * card waits.
   *
   * @param {DockCard} card
   */
  claim(card) {
    if (card === "chat") {
      this.chatDock.displaced = false;
      this.chatDock.returnsBesideTopic = false;
    }
    // The composer only narrows the topic, which stays
    if (card !== "composer" && this.topicSplit.wasActiveBefore(card)) {
      this.topicSplit.closeTopic();
    }
    if (card !== "composer") {
      this.composerDock.yieldCard();
    }
    if (card !== "chat") {
      this.chatDock.putAway();
    }
    if (card !== "activity") {
      this.activityDock.close();
    }
  }
}
