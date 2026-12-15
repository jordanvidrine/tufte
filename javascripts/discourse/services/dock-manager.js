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
  @service notificationsDock;
  @service topicSplit;

  /** @returns {DockCard | null} */
  get active() {
    if (this.composerDock.docked) {
      return "composer";
    }
    if (this.chatDock.docked) {
      return "chat";
    }
    if (this.notificationsDock.docked) {
      return "activity";
    }
    return null;
  }

  /** @returns {DockCard[]} */
  get docked() {
    return Object.entries(this.#services)
      .filter(([, card]) => card.docked)
      .map(([name]) => name);
  }

  /**
   * The cards that want the column. Chat asks for it before it docks: its
   * card waits hidden while another holds the column.
   *
   * @returns {DockCard[]}
   */
  get claimants() {
    const claimants = this.docked.filter((card) => card !== "chat");
    return this.chatDock.wanted ? [...claimants, "chat"] : claimants;
  }

  get #services() {
    return {
      composer: this.composerDock,
      chat: this.chatDock,
      activity: this.notificationsDock,
    };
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
      this.notificationsDock.close();
    }
  }
}
