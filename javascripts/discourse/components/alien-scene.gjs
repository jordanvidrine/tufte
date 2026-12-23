import Component from "@glimmer/component";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import htmlClass from "discourse/helpers/html-class";
import Scene from "../lib/alien-scene";

/**
 * @component AlienScene
 * Alien mode's colours, by a class on the root, and the moving scene behind
 * the app frame's cards (alien-mode.js). Each page visited sends a pulse
 * through it. Where it can't be drawn the backdrop stays plain.
 */
export default class AlienScene extends Component {
  @service alienMode;
  @service router;

  run = modifier((element) => {
    const [back, front] = element.querySelectorAll("canvas");
    const scene = new Scene(back, front);
    if (!scene.start()) {
      return;
    }
    const pulse = () => scene.pulse();
    pulse();
    this.router.on("routeDidChange", pulse);
    // Only now can the frame's own backdrop and masks go (alien-mode.scss)
    document.body.classList.add("has-alien-scene");
    return () => {
      document.body.classList.remove("has-alien-scene");
      this.router.off("routeDidChange", pulse);
      scene.stop();
    };
  });

  <template>
    {{#if this.alienMode.active}}
      {{htmlClass "alien-mode"}}
      <div aria-hidden="true" class="alien-scene" {{this.run}}>
        <canvas class="alien-scene__back"></canvas>
        <canvas class="alien-scene__front"></canvas>
      </div>
    {{/if}}
  </template>
}
