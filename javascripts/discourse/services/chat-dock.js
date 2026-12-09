import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import optionalService from "discourse/lib/optional-service";
import { isDockAvailable } from "../lib/dock-available";
import DockPreference from "../lib/dock-preference";

/**
 * Whether the expanded chat drawer sits in its own card after the content
 * (chat-dock.scss), and how wide that card is. The composer's card wins when
 * both would dock.
 */
export default class ChatDock extends Service {
  @service composerDock;
  @service keyValueStore;
  @optionalService chatStateManager;

  preference = new DockPreference(this.keyValueStore, {
    dockedKey: "tufte_chat_docked",
    widthKey: "tufte_chat_dock_width",
    widthProperty: "--chat-dock-width",
  });

  get available() {
    return !!this.chatStateManager && isDockAvailable(getOwner(this));
  }

  /** Whether the drawer would dock if the composer's card weren't there. */
  get wanted() {
    return (
      this.preference.enabled &&
      this.available &&
      this.chatStateManager.isDrawerActive &&
      this.chatStateManager.isDrawerExpanded
    );
  }

  get docked() {
    return this.wanted && !this.composerDock.docked;
  }
}
