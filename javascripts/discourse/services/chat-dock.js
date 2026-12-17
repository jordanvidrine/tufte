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
 */
export default class ChatDock extends Service {
  @service dockManager;
  @service keyValueStore;
  @optionalService chat;
  @optionalService chatStateManager;

  /** Whether another card closed chat, which it can go back to. */
  @tracked displaced = false;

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

  /** Whether the drawer would dock if the composer's card weren't there. */
  get wanted() {
    return (
      this.available &&
      this.chatStateManager.isDrawerActive &&
      this.chatStateManager.isDrawerExpanded
    );
  }

  /** Whether it shows: the dock manager decides between the cards. */
  get docked() {
    return this.dockManager.active === "chat";
  }

  /** Closes chat for another card, remembering to bring it back. */
  putAway() {
    if (!this.wanted) {
      return;
    }
    this.chatStateManager.didCloseDrawer();
    this.chat.activeChannel = null;
    this.displaced = true;
  }

  /** Opens chat in its card again, where it was. */
  bringBack() {
    this.displaced = false;
    this.chatStateManager.prefersDrawer();
    DiscourseURL.routeTo(this.chatStateManager.lastKnownChatURL);
  }

  /** Opens chat in its card, leaving full-page chat for where it was. */
  openInColumn() {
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
