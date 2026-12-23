import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import optionalService from "discourse/lib/optional-service";
import DiscourseURL from "discourse/lib/url";
import { isDockAvailable } from "../lib/dock-available";

/**
 * Whether the expanded chat drawer sits in its own card after the content
 * (app-frame.scss). Outside full page, chat is
 * only ever that card where there's room for it. Another card taking its
 * place closes it; the siderail's chat brings it back (siderail.gjs), as
 * does the dock rail's (dock-rail.gjs).
 *
 * Opened from a topic in the column, the drawer takes the content's place
 * instead, where the topic's list was: the topic is the page, and going to
 * chat's own would close it.
 */
export default class ChatDock extends Service {
  @service dockManager;
  @service keyValueStore;
  @service siderail;
  @service topicSplit;
  @optionalService chat;
  @optionalService chatStateManager;

  /** Whether another card closed chat, which it can go back to. */
  @tracked displaced = false;

  /** Whether the drawer opens in the content's place, beside the topic. */
  @tracked besideTopic = false;

  /** Whether chat goes back there once the composer leaves the column. */
  @tracked returnsBesideTopic = false;

  // While chat opens somewhere other than beside the topic
  #placeChosen = false;

  /**
   * Whether an open drawer docks: for anyone who can read chat, visitors
   * reading public channels included, as a frame with the dock rail shows
   * the drawer only docked (app-frame.scss).
   */
  get available() {
    return (
      !!this.chatStateManager &&
      !!this.chat?.canSubscribeToChat &&
      isDockAvailable(getOwner(this))
    );
  }

  /** Whether the rail offers chat: as the siderail's place, for chatters. */
  get offered() {
    return this.available && !!this.chat.userCanChat;
  }

  get #drawerOpen() {
    return (
      this.available &&
      this.chatStateManager.isDrawerActive &&
      this.chatStateManager.isDrawerExpanded
    );
  }

  /** Whether the drawer has the content's place, beside the topic. */
  get inContent() {
    return this.besideTopic && this.#drawerOpen && this.topicSplit.onTopic;
  }

  /** Whether the drawer would dock if the composer's card weren't there. */
  get wanted() {
    return this.#drawerOpen && !this.inContent;
  }

  /** Whether it shows: the dock manager decides between the cards. */
  get docked() {
    return this.dockManager.active === "chat";
  }

  /** Closes chat for another card, remembering to bring it back. */
  putAway() {
    if (!this.#drawerOpen) {
      return;
    }
    const wasInContent = this.inContent;
    this.close();
    this.returnsBesideTopic = wasInContent;
    this.displaced = !wasInContent;
  }

  /** Opens chat in its card again, where it was. */
  bringBack() {
    this.displaced = false;
    this.besideTopic = false;
    this.returnsBesideTopic = false;
    this.chatStateManager.prefersDrawer();
    this.#routeInPlace(this.chatStateManager.lastKnownChatURL);
  }

  /**
   * Whether a chat page opens in the content's place rather than replacing
   * the topic in the column.
   *
   * @param {import("@ember/routing/route-info").default} route
   * @returns {boolean}
   */
  opensBesideTopic(route) {
    return (
      this.topicSplit.fitsChat &&
      !this.inContent &&
      !this.#placeChosen &&
      getOwner(this).lookup("service:chat-drawer-router").canHandleRoute(route)
    );
  }

  /** Has the chat page being opened take the content's place. */
  claimContent() {
    this.displaced = false;
    this.returnsBesideTopic = false;
    this.besideTopic = true;
    this.chatStateManager.prefersDrawer();
  }

  /** Puts chat back beside the topic after the composer. */
  returnBesideTopic() {
    this.claimContent();
    DiscourseURL.routeTo(this.chatStateManager.lastKnownChatURL);
  }

  /** Leaves the topic for chat, across the full width. */
  openFullPage() {
    const url = this.chatStateManager.lastKnownChatURL;
    this.close();
    this.chatStateManager.prefersFullPage();
    this.#routeInPlace(url);
  }

  #routeInPlace(url) {
    this.#placeChosen = true;
    try {
      DiscourseURL.routeTo(url);
    } finally {
      this.#placeChosen = false;
    }
  }

  /** Closes chat where it was beside a topic that is gone or widened. */
  leaveTopic() {
    this.returnsBesideTopic = false;
    if (!this.besideTopic) {
      return;
    }
    this.besideTopic = false;
    if (this.#drawerOpen) {
      this.siderail.rememberChat(this.chatStateManager.lastKnownChatURL);
      this.chatStateManager.prefersFullPage();
      this.close();
    }
  }

  /** Forgets the content's place once the drawer was closed there. */
  settle() {
    if (!this.#drawerOpen) {
      this.besideTopic = false;
    }
  }

  /**
   * Opens chat in its card, leaving full-page chat for where it was. Beside a
   * topic, the two change places.
   */
  openInColumn() {
    if (this.inContent) {
      this.topicSplit.fullWidth = true;
      this.besideTopic = false;
      return;
    }
    if (!this.chatStateManager.isFullPageActive) {
      this.bringBack();
      return;
    }
    this.displaced = false;
    this.chatStateManager.prefersDrawer();
    DiscourseURL.routeTo(this.chatStateManager.lastKnownAppURL).then(() => {
      DiscourseURL.routeTo(this.chatStateManager.lastKnownChatURL);
    });
  }

  /** Closes chat, not to come back on its own. */
  close() {
    this.besideTopic = false;
    this.chatStateManager.didCloseDrawer();
    this.chat.activeChannel = null;
  }

  toggle() {
    if (this.docked) {
      this.close();
    } else {
      this.openInColumn();
    }
  }
}
