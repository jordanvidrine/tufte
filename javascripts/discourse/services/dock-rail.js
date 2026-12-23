import { tracked } from "@glimmer/tracking";
import Service, { service } from "@ember/service";

const TOOLS_KEY = "tufte_dock_rail_tools";

/**
 * The tools the user put on the dock rail (dock-rail.gjs), in the order they
 * were added. Notifications are always there, and not among them.
 */
export default class DockRail extends Service {
  @service keyValueStore;

  /** @type {string[]} */
  @tracked tools = this.#saved();

  /**
   * @param {string} name
   * @returns {boolean}
   */
  has(name) {
    return this.tools.includes(name);
  }

  /**
   * Keeps the tools picked, new ones after the others. Tools that weren't
   * offered, as while their plugin is off, stay as they were.
   *
   * @param {string[]} names - Every tool now picked.
   * @param {string[]} offered - The tools there were to pick from.
   */
  pick(names, offered) {
    const kept = this.tools.filter(
      (name) => names.includes(name) || !offered.includes(name)
    );
    this.tools = [...kept, ...names.filter((name) => !kept.includes(name))];
    this.keyValueStore.setObject({ key: TOOLS_KEY, value: this.tools });
  }

  #saved() {
    const saved = this.keyValueStore.getObject(TOOLS_KEY);
    return Array.isArray(saved) ? saved : [];
  }
}
