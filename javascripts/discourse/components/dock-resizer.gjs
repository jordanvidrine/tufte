import Component from "@glimmer/component";
import { action } from "@ember/object";
import { bind } from "discourse/lib/decorators";
import DResizeSeparator from "discourse/ui-kit/d-resize-separator";

const MIN_WIDTH = 320;

/**
 * @component DockResizer
 * A docked card's inner edge, dragged to resize the card.
 *
 * @param {DockPreference} preference - The card's saved width.
 * @param {Function} measure - Returns the card's element.
 * @param {string} label - The separator's translated name.
 */
export default class DockResizer extends Component {
  willDestroy() {
    super.willDestroy(...arguments);
    document.body.classList.remove("is-dock-resizing");
  }

  @bind
  maxWidth() {
    return Math.max(MIN_WIDTH, window.innerWidth / 2);
  }

  // The content's width follows the drag rather than easing behind it
  @action
  start() {
    document.body.classList.add("is-dock-resizing");
  }

  @action
  preview(size) {
    this.args.preference.previewWidth(size);
  }

  @action
  commit(size) {
    this.args.preference.commitWidth(size);
    document.body.classList.remove("is-dock-resizing");
  }

  <template>
    <DResizeSeparator
      class="dock-resizer"
      @axis="horizontal"
      @label={{@label}}
      @max={{this.maxWidth}}
      @measure={{@measure}}
      @min={{MIN_WIDTH}}
      @onResize={{this.preview}}
      @onResizeEnd={{this.commit}}
      @onResizeStart={{this.start}}
      @side="end"
    />
  </template>
}
