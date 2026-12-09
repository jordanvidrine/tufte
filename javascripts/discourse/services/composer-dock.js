import { get } from "@ember/object";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import Composer from "discourse/models/composer";
import { isDockAvailable } from "../lib/dock-available";
import DockPreference from "../lib/dock-preference";

/**
 * Whether the composer sits in its own card after the content
 * (composer-dock.scss), and how wide that card is.
 */
export default class ComposerDock extends Service {
  @service composer;
  @service keyValueStore;

  preference = new DockPreference(this.keyValueStore, {
    dockedKey: "tufte_composer_docked",
    widthKey: "tufte_composer_dock_width",
    widthProperty: "--composer-dock-width",
  });

  get available() {
    return isDockAvailable(getOwner(this));
  }

  // Saving keeps the card, so the composer doesn't jump while it posts.
  get docked() {
    const state = get(this.composer, "model.composeState");
    return (
      this.preference.enabled &&
      this.available &&
      (state === Composer.OPEN || state === Composer.SAVING)
    );
  }
}
