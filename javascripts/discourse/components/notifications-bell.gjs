import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

/**
 * @component NotificationsBell
 * The dock rail's bell, which opens and closes the notifications column
 * (activity-dock.gjs). Where the column has no room, the bell is in the
 * sidebar's user panel instead.
 */
export default class NotificationsBell extends Component {
  @service activityDock;

  @action
  toggle() {
    this.activityDock.toggle();
  }

  <template>
    {{#if this.activityDock.available}}
      <button
        ...attributes
        aria-pressed={{if this.activityDock.notificationsShown "true" "false"}}
        class={{dConcatClass
          "btn btn-icon no-text btn-transparent notifications-bell"
          (if this.activityDock.notificationsShown "is-active")
        }}
        title={{i18n "user.notifications"}}
        type="button"
        {{on "click" this.toggle}}
      >
        {{dIcon "bell"}}
        {{#if this.activityDock.count}}
          <span class="badge-notification">{{this.activityDock.count}}</span>
        {{/if}}
      </button>
    {{/if}}
  </template>
}
