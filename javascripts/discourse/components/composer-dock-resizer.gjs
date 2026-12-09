import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";
import DResizeSeparator from "discourse/ui-kit/d-resize-separator";
import { i18n } from "discourse-i18n";

const MIN_WIDTH = 320;

/**
 * @component ComposerDockResizer
 * The docked composer card's inner edge, dragged to resize the card.
 */
export default class ComposerDockResizer extends Component {
  @service composerDock;

  @bind
  replyControl() {
    return document.getElementById("reply-control");
  }

  @bind
  maxWidth() {
    return Math.max(MIN_WIDTH, window.innerWidth / 2);
  }

  @action
  preview(size) {
    this.composerDock.previewWidth(size);
  }

  @action
  commit(size) {
    this.composerDock.commitWidth(size);
  }

  <template>
    {{#if this.composerDock.docked}}
      <DResizeSeparator
        class="composer-dock-resizer"
        @axis="horizontal"
        @label={{i18n (themePrefix "composer_dock.resize")}}
        @max={{this.maxWidth}}
        @measure={{this.replyControl}}
        @min={{MIN_WIDTH}}
        @onResize={{this.preview}}
        @onResizeEnd={{this.commit}}
        @side="end"
      />
    {{/if}}
  </template>
}
