import Component from "@glimmer/component";
import { service } from "@ember/service";
import bodyClass from "discourse/helpers/body-class";

/**
 * @component ComposerDock
 * Marks the page while the composer is docked, for composer-dock.scss.
 */
export default class ComposerDock extends Component {
  @service composerDock;

  <template>
    {{#if this.composerDock.docked}}
      {{bodyClass "has-docked-composer"}}
    {{/if}}
  </template>
}
