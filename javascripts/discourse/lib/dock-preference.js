import { tracked } from "@glimmer/tracking";
import WidthPreference from "./width-preference";

/**
 * A docked card's saved preferences: whether it docks at all, and its width.
 */
export default class DockPreference extends WidthPreference {
  @tracked enabled;

  #dockedKey;
  #keyValueStore;

  /**
   * @param {object} keyValueStore - Core's key-value store service.
   * @param {object} options
   * @param {string} options.dockedKey - Where the docked choice is stored.
   * @param {string} options.widthKey - Where the width is stored.
   * @param {string} options.widthProperty - The custom property for the width.
   */
  constructor(keyValueStore, { dockedKey, widthKey, widthProperty }) {
    super(keyValueStore, { key: widthKey, property: widthProperty });
    this.#keyValueStore = keyValueStore;
    this.#dockedKey = dockedKey;
    this.enabled = keyValueStore.get(dockedKey) !== "false";
  }

  toggle() {
    this.enabled = !this.enabled;
    this.#keyValueStore.set({
      key: this.#dockedKey,
      value: String(this.enabled),
    });
  }
}
