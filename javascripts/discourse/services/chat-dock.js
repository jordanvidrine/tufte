import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import optionalService from "discourse/lib/optional-service";
import DiscourseURL from "discourse/lib/url";
import { isDockAvailable } from "../lib/dock-available";
import WidthPreference from "../lib/width-preference";

/**
 * Whether the expanded chat drawer sits in its own card after the content
 * (app-frame.scss), and how wide that card is. Outside full page, chat is
 * only ever that card where there's room for it. Another card taking its
 * place closes it; the siderail's chat brings it back (siderail.gjs).
 */
export default class ChatDock extends Service {
  @service composerDock;
  @service keyValueStore;
  @optionalService chat;
  @optionalService chatStateManager;

  /** Whether another card closed chat, which it can go back to. */
  @tracked displaced = false;

  width = new WidthPreference(this.keyValueStore, {
    key: "tufte_chat_dock_width",
    property: "--chat-dock-width",
  });

  get available() {
    return !!this.chatStateManager && isDockAvailable(getOwner(this));
  }

  /** Whether the drawer would dock if the composer's card weren't there. */
  get wanted() {
    return (
      this.available &&
      this.chatStateManager.isDrawerActive &&
      this.chatStateManager.isDrawerExpanded
    );
  }

  get docked() {
    return this.wanted && !this.composerDock.docked;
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
}
