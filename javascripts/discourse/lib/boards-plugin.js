const PREFIX = "discourse/plugins/boards/discourse/";

const PARTS = {
  Board: ["models/board", "default"],
  BoardViewer: ["components/boards-board-viewer", "default"],
  ConstraintFixModal: ["components/modal/boards-constraint-fix", "default"],
  sortCardsForColumn: ["lib/boards-card-ordering", "sortCardsForColumn"],
};

// Used when there, without which the theme still works
const EXTRAS = {
  animateCardReorder: ["lib/boards-motion", "animateCardReorder"],
  captureCardRects: ["lib/boards-motion", "captureCardRects"],
};

/**
 * @typedef {object} BoardsPlugin
 * @property {any} Board
 * @property {any} BoardViewer
 * @property {any} ConstraintFixModal
 * @property {(column: object, cards: object[]) => object[]} sortCardsForColumn
 * @property {Function} [animateCardReorder] - Slides cards from where
 *   captureCardRects saw them.
 * @property {(container: HTMLElement) => Map} [captureCardRects]
 */

/**
 * The boards plugin's parts the theme uses, or null unless every one is
 * there. Read at runtime, as a theme can't import a plugin's modules; an
 * update that moves one turns the boards column off rather than breaking it.
 *
 * @returns {BoardsPlugin | null}
 */
export function boardsPlugin() {
  const parts = {};
  for (const [name, [path, exported]] of Object.entries(PARTS)) {
    parts[name] = pluginExport(path, exported);
    if (!parts[name]) {
      return null;
    }
  }
  for (const [name, [path, exported]] of Object.entries(EXTRAS)) {
    parts[name] = pluginExport(path, exported);
  }
  return parts;
}

function pluginExport(path, exported) {
  const module = globalThis.requirejs?.entries?.[PREFIX + path]
    ? globalThis.requirejs(PREFIX + path)
    : null;
  return module?.[exported] ?? null;
}
