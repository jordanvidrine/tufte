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
 * (notifications-dock.gjs). Where the column has no room, the bell is in the
 * sidebar's user panel instead.
 */
export default class NotificationsBell extends Component {
  @service notificationsDock;

  @action
  toggle() {
    this.notificationsDock.toggle();
  }

  <template>
    {{#if this.notificationsDock.available}}
      <button
        ...attributes
        aria-pressed={{if
          this.notificationsDock.notificationsShown
          "true"
          "false"
        }}
        class={{dConcatClass
          "btn btn-icon no-text btn-transparent notifications-bell"
          (if this.notificationsDock.notificationsShown "is-active")
        }}
        title={{i18n "user.notifications"}}
        type="button"
        {{on "click" this.toggle}}
      >
        {{dIcon "bell"}}
        {{#if this.notificationsDock.count}}
          <span
            class="badge-notification"
          >{{this.notificationsDock.count}}</span>
        {{/if}}
      </button>
    {{/if}}
  </template>
}
