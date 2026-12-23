import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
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
   * Adds a tool after the others, or takes it off.
   *
   * @param {string} name
   */
  @action
  toggle(name) {
    this.tools = this.has(name)
      ? this.tools.filter((tool) => tool !== name)
      : [...this.tools, name];
    this.keyValueStore.setObject({ key: TOOLS_KEY, value: this.tools });
  }

  #saved() {
    const saved = this.keyValueStore.getObject(TOOLS_KEY);
    return Array.isArray(saved) ? saved : [];
  }
}
