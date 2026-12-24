import Component from "@glimmer/component";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import htmlClass from "discourse/helpers/html-class";
import { eq } from "discourse/truth-helpers";
import StringLights from "../lib/string-lights";

/**
 * @component Christmas
 * Christmas mode (look.js): its colours, by a class on the root, wrapping
 * paper behind the app frame's cards, and string lights over the
 * content's corner. Its fire is in the sidebar (hearth.gjs).
 */
export default class Christmas extends Component {
  @service look;

  hangLights = modifier((canvas) => {
    const lights = new StringLights(canvas, {
      still: window.matchMedia("(prefers-reduced-motion: reduce)").matches,
    });
    lights.start();
    return () => lights.stop();
  });

  <template>
    {{#if (eq this.look.active "christmas")}}
      {{htmlClass "christmas-mode"}}
      <div aria-hidden="true" class="christmas">
        <div class="christmas__paper --top"></div>
        <div class="christmas__paper --bottom"></div>
        <canvas class="christmas__lights" {{this.hangLights}}></canvas>
      </div>
    {{/if}}
  </template>
}
