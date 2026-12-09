import { tracked } from "@glimmer/tracking";

/**
 * A docked card's saved preferences: whether it docks at all, and its width,
 * which is written to a CSS custom property on the root as well.
 */
export default class DockPreference {
  @tracked enabled;

  #dockedKey;
  #keyValueStore;
  #widthKey;
  #widthProperty;

  /**
   * @param {object} keyValueStore - Core's key-value store service.
   * @param {object} options
   * @param {string} options.dockedKey - Where the docked choice is stored.
   * @param {string} options.widthKey - Where the width is stored.
   * @param {string} options.widthProperty - The custom property for the width.
   */
  constructor(keyValueStore, { dockedKey, widthKey, widthProperty }) {
    this.#keyValueStore = keyValueStore;
    this.#dockedKey = dockedKey;
    this.#widthKey = widthKey;
    this.#widthProperty = widthProperty;
    this.enabled = keyValueStore.get(dockedKey) !== "false";
    this.#applyWidth(parseFloat(keyValueStore.get(widthKey)));
  }

  toggle() {
    this.enabled = !this.enabled;
    this.#keyValueStore.set({
      key: this.#dockedKey,
      value: String(this.enabled),
    });
  }

  previewWidth(size) {
    this.#applyWidth(size);
  }

  commitWidth(size) {
    this.#applyWidth(size);
    this.#keyValueStore.set({ key: this.#widthKey, value: String(size) });
  }

  // Unset, the stylesheet's default width applies.
  #applyWidth(size) {
    if (size > 0) {
      document.documentElement.style.setProperty(
        this.#widthProperty,
        `${size}px`
      );
    }
  }
}
