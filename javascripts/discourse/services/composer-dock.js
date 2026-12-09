import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import Composer from "discourse/models/composer";
import { isAppFrame } from "../lib/app-frame";

const DOCKED_KEY = "tufte_composer_docked";
const WIDTH_KEY = "tufte_composer_dock_width";

/**
 * Whether the composer sits in its own card after the content
 * (composer-dock.scss), and how wide that card is. Both are kept per browser.
 */
export default class ComposerDock extends Service {
  @service capabilities;
  @service composer;
  @service keyValueStore;

  @tracked enabled = this.keyValueStore.get(DOCKED_KEY) !== "false";

  constructor() {
    super(...arguments);
    this.#applyWidth(parseFloat(this.keyValueStore.get(WIDTH_KEY)));
  }

  /** Whether the page has room for the card. */
  get available() {
    return isAppFrame(getOwner(this)) && this.capabilities.viewport.lg;
  }

  // Saving keeps the card, so the composer doesn't jump while it posts.
  get docked() {
    const state = get(this.composer, "model.composeState");
    return (
      this.enabled &&
      this.available &&
      (state === Composer.OPEN || state === Composer.SAVING)
    );
  }

  toggle() {
    this.enabled = !this.enabled;
    this.keyValueStore.set({ key: DOCKED_KEY, value: String(this.enabled) });
  }

  previewWidth(size) {
    this.#applyWidth(size);
  }

  commitWidth(size) {
    this.#applyWidth(size);
    this.keyValueStore.set({ key: WIDTH_KEY, value: String(size) });
  }

  // Unset, the stylesheet's default width applies.
  #applyWidth(size) {
    if (size > 0) {
      document.documentElement.style.setProperty(
        "--composer-dock-width",
        `${size}px`
      );
    }
  }
}
