import Component from "@glimmer/component";
import { service } from "@ember/service";
import bodyClass from "discourse/helpers/body-class";

// Pages core and plugins leave unmarked, by route
const CLASSES = {
  "userActivity.drafts": "user-drafts-page",
};

/**
 * @component PageClasses
 * Marks pages the theme restyles that core and plugins leave unmarked:
 * the drafts page (drafts-page.scss).
 */
export default class PageClasses extends Component {
  @service router;

  get className() {
    return CLASSES[this.router.currentRouteName];
  }

  <template>
    {{#if this.className}}
      {{bodyClass this.className}}
    {{/if}}
  </template>
}
