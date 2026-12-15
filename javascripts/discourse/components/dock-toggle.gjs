import Component from "@glimmer/component";
import { action } from "@ember/object";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";

/**
 * @component DockToggle
 * Moves a card between its docked place beside the content and core's
 * floating one, along the bottom. Its icon shows where the card will go.
 *
 * @param {DockPreference} preference - The card's saved choice.
 */
export default class DockToggle extends Component {
  get icon() {
    return this.args.preference.enabled
      ? "tufte-panel-bottom"
      : "tufte-panel-right";
  }

  get title() {
    return i18n(
      themePrefix(this.args.preference.enabled ? "dock.undock" : "dock.dock")
    );
  }

  @action
  toggle() {
    this.args.preference.toggle();
  }

  <template>
    <DButton
      ...attributes
      class="btn-transparent dock-toggle"
      @action={{this.toggle}}
      @icon={{this.icon}}
      @preventFocus={{true}}
      @translatedTitle={{this.title}}
    />
  </template>
}
