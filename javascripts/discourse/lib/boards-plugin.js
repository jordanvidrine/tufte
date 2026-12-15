const PREFIX = "discourse/plugins/boards/discourse/";

// What the theme uses of the plugin: a module's path, and its export
const PARTS = {
  Board: ["models/board", "default"],
  BoardViewer: ["components/boards-board-viewer", "default"],
  ConstraintFixModal: ["components/modal/boards-constraint-fix", "default"],
  sortCardsForColumn: ["lib/boards-card-ordering", "sortCardsForColumn"],
};

/**
 * @typedef {object} BoardsPlugin
 * @property {any} Board
 * @property {any} BoardViewer
 * @property {any} ConstraintFixModal
 * @property {(column: object, cards: object[]) => object[]} sortCardsForColumn
 */

/**
 * The boards plugin's parts the theme uses, or null unless every one is
 * there. Read at runtime, as a theme can't import a plugin's modules; an
 * update that moves one turns the boards column off rather than breaking it.
 *
 * @returns {BoardsPlugin | null}
 */
export function boardsPlugin() {
  const entries = globalThis.requirejs?.entries;
  const parts = {};
  for (const [name, [path, exported]] of Object.entries(PARTS)) {
    const module = entries?.[PREFIX + path]
      ? globalThis.requirejs(PREFIX + path)
      : null;
    if (!module?.[exported]) {
      return null;
    }
    parts[name] = module[exported];
  }
  return parts;
}
