const PREFIX = "discourse/plugins/boards/discourse/";

/**
 * One of the boards plugin's modules, or null where it isn't installed. Read
 * at runtime, as a theme can't import a plugin's modules.
 *
 * @param {string} path - The module's path in the plugin, e.g. "models/board".
 * @returns {object|null}
 */
export function boardsModule(path) {
  const name = PREFIX + path;
  return globalThis.requirejs?.entries?.[name]
    ? globalThis.requirejs(name)
    : null;
}
