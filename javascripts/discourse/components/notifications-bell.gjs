import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/ui-kit/d-button";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import { i18n } from "discourse-i18n";

/**
 * @component NotificationsBell
 * The dock rail's bell, which opens and closes the notifications column
 * (activity-dock.gjs). Where the column has no room, the bell is in the
 * sidebar's user panel instead.
 */
export default class NotificationsBell extends Component {
  @service activityDock;

  get label() {
    const count = this.activityDock.count;
    return count
      ? i18n(themePrefix("notifications_bell.with_count"), { count })
      : i18n("user.notifications");
  }

  @action
  toggle() {
    this.activityDock.toggle();
  }

  <template>
    {{#if this.activityDock.available}}
      <DButton
        ...attributes
        class={{dConcatClass
          "btn-transparent notifications-bell"
          (if this.activityDock.notificationsShown "is-active")
        }}
        @action={{this.toggle}}
        @ariaPressed={{if this.activityDock.notificationsShown true false}}
        @icon="bell"
        @translatedAriaLabel={{this.label}}
        @translatedTitle={{this.label}}
      >
        {{#if this.activityDock.count}}
          <span
            aria-hidden="true"
            class="badge-notification"
          >{{this.activityDock.count}}</span>
        {{/if}}
      </DButton>
    {{/if}}
  </template>
}
