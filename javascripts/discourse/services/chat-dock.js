import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import optionalService from "discourse/lib/optional-service";
import { isDockAvailable } from "../lib/dock-available";
import WidthPreference from "../lib/width-preference";

/**
 * Whether the expanded chat drawer sits in its own card after the content
 * (app-frame.scss), and how wide that card is. Outside full page, chat is
 * only ever that card where there's room for it. The composer's card wins
 * when both would dock.
 */
export default class ChatDock extends Service {
  @service composerDock;
  @service keyValueStore;
  @optionalService chatStateManager;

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
}
