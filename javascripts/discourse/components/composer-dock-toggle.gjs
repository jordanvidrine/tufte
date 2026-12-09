import Component from "@glimmer/component";
import { get } from "@ember/object";
import { service } from "@ember/service";
import Composer from "discourse/models/composer";
import DockToggle from "./dock-toggle";

/**
 * @component ComposerDockToggle
 * The dock toggle among the composer's own buttons.
 */
export default class ComposerDockToggle extends Component {
  @service composer;
  @service composerDock;

  // Core shows the same buttons on the minimized bar, where docking is moot
  get show() {
    return (
      this.composerDock.available &&
      get(this.composer, "model.composeState") === Composer.OPEN
    );
  }

  <template>
    {{#if this.show}}
      <DockToggle
        class="btn-small"
        @preference={{this.composerDock.preference}}
      />
    {{/if}}
  </template>
}
