/**
 * A box's saved width, written to a CSS custom property as well, so the
 * stylesheet sizes the box from it.
 */
export default class WidthPreference {
  #element;
  #key;
  #keyValueStore;
  #property;

  /**
   * @param {object} keyValueStore - Core's key-value store service.
   * @param {object} options
   * @param {string} options.key - Where the width is stored.
   * @param {string} options.property - The custom property for the width.
   * @param {HTMLElement} [options.element] - Where the property is set: the
   *   root by default, or lower to outrank a value core sets there.
   */
  constructor(keyValueStore, { key, property, element }) {
    this.#keyValueStore = keyValueStore;
    this.#key = key;
    this.#property = property;
    this.#element = element ?? document.documentElement;
    this.#apply(parseFloat(keyValueStore.get(key)));
  }

  previewWidth(size) {
    this.#apply(size);
  }

  commitWidth(size) {
    this.#apply(size);
    this.#keyValueStore.set({ key: this.#key, value: String(size) });
  }

  /** Back to the stylesheet's width. */
  reset() {
    this.#keyValueStore.remove(this.#key);
    this.#element.style.removeProperty(this.#property);
  }

  // Unset, the stylesheet's width applies.
  #apply(size) {
    if (size > 0) {
      this.#element.style.setProperty(this.#property, `${size}px`);
    }
  }
}
