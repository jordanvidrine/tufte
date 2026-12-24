import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { eq } from "discourse/truth-helpers";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import FireSound from "../lib/fire-sound";
import HearthScene from "../lib/hearth-scene";
import Radio from "../lib/radio";
import { loadSong, saveSong } from "../lib/radio-song";
import { runFrames } from "../lib/run-frames";

const MUTED_KEY = "tufte_hearth_muted";
const POPS_A_SECOND = 0.35;

/**
 * @component Hearth
 * The fireplace at the foot of the sidebar in Christmas mode. The radio beside
 * it plays when clicked, a song dropped on it if there is one.
 */
export default class Hearth extends Component {
  @service keyValueStore;
  @service look;
  @service toasts;

  @tracked muted = this.keyValueStore.get(MUTED_KEY) === "true";
  @tracked playing = false;
  @tracked songOver = false;

  burn = modifier((element) => {
    const scene = new HearthScene(element.querySelector("canvas"));
    const sound = new FireSound();
    const still = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    this.#scene = scene;

    const fit = () => {
      scene.resize(element.clientWidth);
      const button = element.querySelector(".hearth__radio");
      for (const [side, length] of Object.entries(scene.radio)) {
        button.style[side] = `${length}px`;
      }
    };
    const resizes = new ResizeObserver(fit);
    resizes.observe(element);
    fit();
    sound.start();

    // Still, it's drawn anew only for what's changed
    const stop = runFrames(still ? 0.5 : 16, (elapsed, now) => {
      sound.update(this.muted, elapsed);
      if (!still && Math.random() < POPS_A_SECOND * elapsed) {
        scene.pop();
        if (!this.muted) {
          sound.pop();
        }
      }
      scene.draw(elapsed, still ? 1 : now);
    });

    return () => {
      stop();
      resizes.disconnect();
      sound.stop();
      this.#radio.stop();
    };
  });

  #scene;
  #radio = new Radio();

  get radioLabel() {
    return i18n(
      themePrefix(this.playing ? "hearth.radio_off" : "hearth.radio_on")
    );
  }

  get soundLabel() {
    return i18n(themePrefix(this.muted ? "hearth.unmute" : "hearth.mute"));
  }

  @action
  async toggleRadio() {
    this.#tune(!this.playing, this.playing ? null : await loadSong());
  }

  @action
  offerSong(event) {
    if (event.dataTransfer.types.includes("Files")) {
      event.preventDefault();
      event.stopPropagation();
      this.songOver = true;
    }
  }

  @action
  withdrawSong() {
    this.songOver = false;
  }

  @action
  async takeSong(event) {
    event.preventDefault();
    event.stopPropagation();
    this.songOver = false;
    const [file] = event.dataTransfer.files;
    if (!file?.type.startsWith("audio/")) {
      this.toasts.error({
        duration: "short",
        data: { message: i18n(themePrefix("hearth.not_a_song")) },
      });
      return;
    }
    this.#tune(true, file);
    try {
      await saveSong(file);
    } catch {
      // No room for it, or a private window: it plays this once
    }
  }

  #tune(playing, song) {
    if (this.isDestroying) {
      return;
    }
    this.#radio.stop();
    if (playing) {
      this.#radio.start(song);
    }
    this.playing = playing;
    this.#scene.playing = playing;
  }

  @action
  toggleMuted() {
    this.muted = !this.muted;
    this.keyValueStore.set({ key: MUTED_KEY, value: String(this.muted) });
  }

  <template>
    {{#if (eq this.look.active "christmas")}}
      <div class="hearth" {{this.burn}}>
        <div class="hearth__scene">
          <canvas
            aria-label={{i18n (themePrefix "hearth.label")}}
            role="img"
          ></canvas>
          <button
            class={{dConcatClass
              "btn-transparent hearth__radio"
              (if this.songOver "--over")
            }}
            title={{this.radioLabel}}
            type="button"
            aria-label={{this.radioLabel}}
            aria-pressed={{if this.playing "true" "false"}}
            {{on "click" this.toggleRadio}}
            {{on "dragleave" this.withdrawSong}}
            {{on "dragover" this.offerSong}}
            {{on "drop" this.takeSong}}
          ></button>
        </div>
        <button
          class={{dConcatClass
            "btn btn-icon no-text btn-transparent hearth__sound"
            (if this.muted "--muted")
          }}
          title={{this.soundLabel}}
          type="button"
          aria-label={{this.soundLabel}}
          {{on "click" this.toggleMuted}}
        >
          {{dIcon (if this.muted "tufte-muted" "tufte-sound")}}
        </button>
      </div>
    {{/if}}
  </template>
}
