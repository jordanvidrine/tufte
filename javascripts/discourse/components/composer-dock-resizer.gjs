import Component from "@glimmer/component";
import { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";
import { i18n } from "discourse-i18n";
import DockResizer from "./dock-resizer";

/**
 * @component ComposerDockResizer
 * The docked composer card's resize edge.
 */
export default class ComposerDockResizer extends Component {
  @service composerDock;

  @bind
  replyControl() {
    return document.getElementById("reply-control");
  }

  <template>
    {{#if this.composerDock.docked}}
      <DockResizer
        @label={{i18n (themePrefix "composer_dock.resize")}}
        @measure={{this.replyControl}}
        @preference={{this.composerDock.preference}}
      />
    {{/if}}
  </template>
}
