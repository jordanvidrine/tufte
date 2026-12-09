import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";

/**
 * @component ComposerDockToggle
 * Moves the composer between its card beside the content and core's place
 * at the bottom of the page.
 */
export default class ComposerDockToggle extends Component {
  @service composerDock;

  get title() {
    return i18n(
      themePrefix(
        this.composerDock.enabled
          ? "composer_dock.undock"
          : "composer_dock.dock"
      )
    );
  }

  @action
  toggle() {
    this.composerDock.toggle();
  }

  <template>
    {{#if this.composerDock.available}}
      <DButton
        class="btn-transparent btn-small composer-dock-toggle"
        @action={{this.toggle}}
        @icon="tufte-sidebar"
        @preventFocus={{true}}
        @translatedTitle={{this.title}}
      />
    {{/if}}
  </template>
}
