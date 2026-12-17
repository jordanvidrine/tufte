import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import Composer from "discourse/models/composer";
import { i18n } from "discourse-i18n";
import { isDockAvailable } from "../lib/dock-available";
import DockPreference from "../lib/dock-preference";

/**
 * Whether the composer sits in its own card after the content
 * (app-frame.scss).
 */
export default class ComposerDock extends Service {
  @service composer;
  @service dockBoards;
  @service keyValueStore;

  /**
   * A copy of the card's contents from just before core started saving.
   * Core swaps the editor for a bar while it saves; the card shows this
   * instead (composer-dock.gjs).
   */
  @tracked snapshot = null;

  preference = new DockPreference(this.keyValueStore, "tufte_composer_docked");

  #floating = new WeakMap();

  get available() {
    return isDockAvailable(getOwner(this));
  }

  get saving() {
    return get(this.composer, "model.composeState") === Composer.SAVING;
  }

  get savingSnapshot() {
    return this.saving ? this.snapshot : null;
  }

  // Saving keeps the card, so the composer doesn't jump while it posts.
  get docked() {
    const state = get(this.composer, "model.composeState");
    return (
      this.preference.enabled &&
      this.available &&
      (state === Composer.OPEN || state === Composer.SAVING) &&
      !this.#floats(this.composer.model)
    );
  }

  /**
   * Minimizes the docked composer for another card. A post being saved
   * keeps the card: the other card docks once the composer closes.
   */
  yieldCard() {
    if (this.docked && !this.saving) {
      this.composer.shrink();
    }
  }

  releaseSnapshot() {
    if (get(this.composer, "model.composeState") !== Composer.SAVING) {
      this.snapshot = null;
    }
  }

  /** Copies the card's contents, as the submit begins. */
  takeSnapshot() {
    const area =
      this.docked && document.querySelector("#reply-control > .reply-area");
    this.snapshot = area ? this.#copy(area) : null;
  }

  // A composer opened from the board in the dock floats: docked, it would
  // take the board's place, and the board links a card to the topic it makes.
  // Decided once, as the composer opens.
  #floats(model) {
    if (!this.#floating.has(model)) {
      this.#floating.set(model, this.dockBoards.inBoard);
    }
    return this.#floating.get(model);
  }

  #copy(area) {
    const copy = area.cloneNode(true);
    copy.classList.add("composer-dock-snapshot");
    copy.inert = true;
    copy.removeAttribute("aria-label");
    copy
      .querySelectorAll("[id]")
      .forEach((element) => element.removeAttribute("id"));

    // Clones keep fields' initial values, not what was typed
    const fields = area.querySelectorAll("input, textarea");
    copy.querySelectorAll("input, textarea").forEach((field, index) => {
      field.value = fields[index]?.value ?? "";
    });

    const button = copy.querySelector(".save-or-cancel .btn-primary");
    if (button) {
      const spinner = document.createElement("span");
      spinner.className = "spinner small";
      button.replaceChildren(spinner, i18n("composer.saving"));
    }

    return copy;
  }
}
