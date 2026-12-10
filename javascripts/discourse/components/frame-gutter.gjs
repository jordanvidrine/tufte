import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { bind } from "discourse/lib/decorators";
import DResizeSeparator from "discourse/ui-kit/d-resize-separator";

/**
 * @component FrameGutter
 * The gap between two cards of the app frame, dragged to resize the card on
 * one side of it. It shows a small bar on hover (frame-gutters.scss), and a
 * double click puts the card back to its default width.
 *
 * @param {WidthPreference} preference - The card's saved width.
 * @param {Function} measure - Returns the card's element.
 * @param {string} label - The separator's translated name.
 * @param {"start"|"end"} side - The side of the page the card sits on.
 * @param {number} min - The narrowest the card may be dragged, in pixels.
 * @param {Function} max - Returns the widest it may be dragged, in pixels.
 */
export default class FrameGutter extends Component {
  willDestroy() {
    super.willDestroy(...arguments);
    document.body.classList.remove("is-frame-resizing");
  }

  // The content's width follows the drag rather than easing behind it
  @action
  start() {
    document.body.classList.add("is-frame-resizing");
  }

  @action
  preview(size) {
    this.args.preference.previewWidth(size);
  }

  @action
  commit(size) {
    this.args.preference.commitWidth(size);
    document.body.classList.remove("is-frame-resizing");
  }

  @bind
  reset() {
    this.args.preference.reset();
  }

  <template>
    <DResizeSeparator
      ...attributes
      class="frame-gutter"
      @axis="horizontal"
      @label={{@label}}
      @max={{@max}}
      @measure={{@measure}}
      @min={{@min}}
      @onResize={{this.preview}}
      @onResizeEnd={{this.commit}}
      @onResizeStart={{this.start}}
      @side={{@side}}
      {{on "dblclick" this.reset}}
    />
  </template>
}
