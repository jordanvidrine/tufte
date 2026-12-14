import { tracked } from "@glimmer/tracking";

/**
 * Whether a card docks beside the content at all, as saved.
 */
export default class DockPreference {
  @tracked enabled;

  #key;
  #keyValueStore;

  /**
   * @param {object} keyValueStore - Core's key-value store service.
   * @param {string} key - Where the choice is stored.
   */
  constructor(keyValueStore, key) {
    this.#keyValueStore = keyValueStore;
    this.#key = key;
    this.enabled = keyValueStore.get(key) !== "false";
  }

  toggle() {
    this.enabled = !this.enabled;
    this.#keyValueStore.set({ key: this.#key, value: String(this.enabled) });
  }
}
