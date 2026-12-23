import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { cancel, later } from "@ember/runloop";
import { service } from "@ember/service";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import { GLYPHS, somethingToSay } from "../lib/alien-speech";

const TICK_MS = 45;
// Ticks each letter flickers for before the next settles
const TICKS_PER_LETTER = 3;

/**
 * @component AlienButton
 * The alien at the siderail's foot, which turns alien mode on and off
 * (alien-mode.js). Hovered, it says something in its own language
 * (alien-speech.js), each letter flickering before it settles.
 */
export default class AlienButton extends Component {
  @service alienMode;

  /** @type {({ path: string | null, settled: boolean })[] | null} */
  @tracked letters = null;

  #phrase;
  #ticks = 0;
  #timer = null;

  willDestroy() {
    super.willDestroy(...arguments);
    cancel(this.#timer);
  }

  // Not a title: its tooltip would cover the bubble
  get label() {
    return i18n(
      themePrefix(
        this.alienMode.on ? "siderail.alien_off" : "siderail.alien_on"
      )
    );
  }

  @action
  speak() {
    cancel(this.#timer);
    this.#phrase = somethingToSay(this.alienMode.on, this.#phrase);
    this.#ticks = window.matchMedia("(prefers-reduced-motion: reduce)").matches
      ? Infinity
      : 0;
    this.#utter();
  }

  @action
  speakToKeyboard(event) {
    if (event.target.matches(":focus-visible")) {
      this.speak();
    }
  }

  @action
  hush() {
    cancel(this.#timer);
    this.letters = null;
  }

  @action
  toggle(event) {
    this.hush();
    this.alienMode.toggle(event.currentTarget);
  }

  #utter() {
    const settled = Math.floor(this.#ticks / TICKS_PER_LETTER);
    this.letters = this.#phrase.map((glyph, index) => {
      const done = index < settled;
      const shown = done ? glyph : Math.floor(Math.random() * GLYPHS.length);
      return { path: glyph === null ? null : GLYPHS[shown], settled: done };
    });

    if (settled < this.#phrase.length) {
      this.#ticks++;
      this.#timer = later(() => this.#utter(), TICK_MS);
    }
  }

  <template>
    <button
      class="btn btn-icon no-text btn-transparent siderail__item siderail__alien"
      type="button"
      aria-label={{this.label}}
      aria-pressed={{if this.alienMode.on "true" "false"}}
      {{on "click" this.toggle}}
      {{on "mouseenter" this.speak}}
      {{on "mouseleave" this.hush}}
      {{on "focus" this.speakToKeyboard}}
      {{on "blur" this.hush}}
    >
      {{dIcon "tufte-alien"}}
      {{#if this.letters}}
        <span aria-hidden="true" class="alien-speech">
          {{#each this.letters key="@index" as |letter|}}
            <svg
              class="alien-speech__letter {{if letter.settled '--settled'}}"
              viewBox="0 0 10 14"
            >
              {{#if letter.path}}
                <path d={{letter.path}} />
              {{/if}}
            </svg>
          {{/each}}
        </span>
      {{/if}}
    </button>
  </template>
}
