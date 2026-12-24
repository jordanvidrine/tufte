import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import dEmoji from "discourse/ui-kit/helpers/d-emoji";
import { i18n } from "discourse-i18n";

/**
 * @component ChristmasButton
 * The tree at the siderail's foot, which puts Christmas mode on and takes it
 * off (look.js).
 */
export default class ChristmasButton extends Component {
  @service look;

  get on() {
    return this.look.current === "christmas";
  }

  get label() {
    return i18n(
      themePrefix(this.on ? "siderail.christmas_off" : "siderail.christmas_on")
    );
  }

  @action
  toggle(event) {
    this.look.toggle("christmas", event.currentTarget);
  }

  <template>
    <button
      class="btn btn-icon no-text btn-transparent siderail__item siderail__christmas"
      title={{this.label}}
      type="button"
      aria-label={{this.label}}
      aria-pressed={{if this.on "true" "false"}}
      {{on "click" this.toggle}}
    >
      {{dEmoji "christmas_tree" skipTitle=true}}
    </button>
  </template>
}
