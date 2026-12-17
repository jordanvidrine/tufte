import BoardViewer from "discourse/plugins/boards/discourse/components/boards-board-viewer" with { discourseImport: "optional" };
import ConstraintFixModal from "discourse/plugins/boards/discourse/components/modal/boards-constraint-fix" with { discourseImport: "optional" };
import { sortCardsForColumn } from "discourse/plugins/boards/discourse/lib/boards-card-ordering" with { discourseImport: "optional" };
import {
  animateCardReorder,
  captureCardRects,
} from "discourse/plugins/boards/discourse/lib/boards-motion" with { discourseImport: "optional" };
import Board from "discourse/plugins/boards/discourse/models/board" with { discourseImport: "optional" };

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
 * The boards plugin's parts the theme uses, or null unless every required
 * one is there. Without the plugin each import is null; an update that
 * moves a module throws where it's read. Either way the boards column turns
 * off rather than breaking.
 *
 * @returns {BoardsPlugin | null}
 */
export function boardsPlugin() {
  const parts = {
    Board: read(() => Board),
    BoardViewer: read(() => BoardViewer),
    ConstraintFixModal: read(() => ConstraintFixModal),
    sortCardsForColumn: read(() => sortCardsForColumn),
  };
  if (Object.values(parts).some((part) => !part)) {
    return null;
  }
  return {
    ...parts,
    // Card motion is a nicety: without it cards move without sliding.
    animateCardReorder: read(() => animateCardReorder),
    captureCardRects: read(() => captureCardRects),
  };
}

function read(part) {
  try {
    return part() ?? null;
  } catch {
    return null;
  }
}
