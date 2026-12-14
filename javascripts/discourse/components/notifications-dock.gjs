import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action } from "@ember/object";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import UserMenu from "discourse/components/user-menu/menu";
import bodyClass from "discourse/helpers/body-class";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { slideOut } from "../lib/dock-ghost";

/**
 * @component NotificationsDock
 * Core's user menu in a card after the content, opened from the siderail's
 * bell (notifications-bell.gjs) or the user menu's shortcut. It stays open as notifications are followed. Only one
 * card docks at a time, so opening it puts away a docked composer or chat.
 */
export default class NotificationsDock extends Component {
  @service appEvents;
  @service chatDock;
  @service composer;
  @service composerDock;
  @service header;
  @service notificationsDock;

  slideOutOnLeave = modifier(
    (element) => () => slideOut(element.cloneNode(true), "--dock-column-width")
  );

  claimDock = modifier(() => {
    next(() => {
      if (this.composerDock.docked) {
        this.composer.shrink();
      }
      this.chatDock.putAway();
    });
  });

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this._onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this._onKeyboardTrigger);
    });
  }

  @action
  close() {
    this.notificationsDock.close();
  }

  // Core closes its menu as an item is followed; the column stays
  @action
  keepOpen() {}

  // Core has already opened the hidden header's user menu; open the column
  @bind
  _onKeyboardTrigger({ type }) {
    if (type !== "user" || !this.notificationsDock.available) {
      return;
    }
    this.header.userVisible = false;
    this.notificationsDock.toggle();
  }

  <template>
    {{#if this.notificationsDock.docked}}
      {{bodyClass "has-docked-notifications"}}
      <aside
        aria-label={{i18n "user.notifications"}}
        class="notifications-dock"
        {{this.claimDock}}
        {{this.slideOutOnLeave}}
      >
        <div class="notifications-dock__header">
          <h2 class="notifications-dock__title">{{i18n
              "user.notifications"
            }}</h2>
          <DButton
            @action={{this.close}}
            @icon="xmark"
            @title="close"
            class="btn-transparent no-text notifications-dock__close"
          />
        </div>
        <UserMenu @closeUserMenu={{this.keepOpen}} />
      </aside>
    {{/if}}
  </template>
}
