import Component from "@glimmer/component";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { slideOut, watchCard } from "../lib/dock-ghost";

/**
 * @component ComposerDock
 * Marks the page while the composer is docked, for app-frame.scss. While a
 * post saves, the card keeps showing what was written.
 */
export default class ComposerDock extends Component {
  @service composerDock;

  // Core's saving bar stays in the card, read out but not shown
  showSnapshot = modifier((element, [snapshot]) => {
    document.getElementById("reply-control")?.append(snapshot);
    return () => {
      snapshot.remove();
      next(() => this.composerDock.releaseSnapshot());
    };
  });

  // Slides out as it leaves the card for the bottom of the page
  slideOutOnLeave = modifier(() => {
    const card = watchCard(() => document.getElementById("reply-control"), {
      quiet: "#reply-control .d-editor",
    });
    return () => {
      card.stop();
      slideOut(card.take(), "--dock-column-width");
    };
  });

  <template>
    {{#if this.composerDock.docked}}
      {{bodyClass "has-docked-composer"}}
      <span hidden {{this.slideOutOnLeave}}></span>
    {{/if}}
    {{#if this.composerDock.savingSnapshot}}
      {{bodyClass "has-docked-composer-saving"}}
      <span
        hidden
        {{this.showSnapshot this.composerDock.savingSnapshot}}
      ></span>
    {{/if}}
  </template>
}
