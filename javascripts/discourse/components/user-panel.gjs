import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import Notifications from "discourse/components/header/user-dropdown/notifications";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { getChatHeaderIcon } from "../lib/chat-header-icon";
import ProfileMenuPopover from "./profile-menu-popover";
import UserMenuPopover from "./user-menu-popover";

/**
 * @component UserPanel
 * The panel at the foot of the sidebar: the profile menu behind your name,
 * chat's icon with its unread badge, and notifications behind the bell.
 * Signed-out visitors get log in and sign up.
 */
export default class UserPanel extends Component {
  @service appEvents;
  @service currentUser;
  @service header;
  @service menu;
  @service site;
  @service siteSettings;

  registerNotificationsButton = modifier((element) => {
    this.#notificationsButton = element;
    return () => (this.#notificationsButton = null);
  });

  /** @type {HTMLElement | null} */
  #notificationsButton = null;

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this._onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this._onKeyboardTrigger);
    });
  }

  get chatIcon() {
    return getChatHeaderIcon();
  }

  get name() {
    return (
      (this.siteSettings.enable_names && this.currentUser.name?.trim()) ||
      this.currentUser.username
    );
  }

  // The badge core shows on the header avatar, in the same order of priority.
  get notificationCount() {
    return (
      this.currentUser.new_personal_messages_notifications_count ||
      this.currentUser.unseen_reviewable_count ||
      this.currentUser.all_unread_notifications_count
    );
  }

  get subtitle() {
    const { status, username } = this.currentUser;
    if (status?.description) {
      return status.description;
    }
    return this.name.toLowerCase() === username.toLowerCase() ? "" : username;
  }

  @action
  openProfileMenu(event) {
    this.menu.show(event.currentTarget, {
      identifier: "sidebar-profile-menu",
      component: ProfileMenuPopover,
      placement: "top-end",
      // Fixed, as the panel is: absolute content starts at the top of the
      // page, and the user menu focuses it before it is placed, scrolling there
      strategy: "fixed",
      modalForMobile: true,
    });
  }

  @action
  openUserMenu(event) {
    this.menu.show(event.currentTarget, {
      identifier: "sidebar-user-menu",
      component: UserMenuPopover,
      placement: "top-start",
      // Fixed, as the panel is: absolute content starts at the top of the
      // page, and the user menu focuses it before it is placed, scrolling there
      strategy: "fixed",
      modalForMobile: true,
    });
  }

  @action
  showLogin() {
    getOwner(this).lookup("route:application").send("showLogin");
  }

  @action
  showSignup() {
    getOwner(this).lookup("route:application").send("showCreateAccount");
  }

  // Core has already opened the header's user menu; open the bell's instead.
  // While the bell is off screen (mobile, collapsed sidebar) core's stays.
  @bind
  _onKeyboardTrigger({ type }) {
    if (
      type !== "user" ||
      this.site.mobileView ||
      this.site.narrowDesktopView ||
      !this.#notificationsButton?.offsetParent
    ) {
      return;
    }

    this.header.userVisible = false;
    this.#notificationsButton.click();
  }

  <template>
    <div class="sidebar-user-panel">
      {{#if this.currentUser}}
        <button
          class="sidebar-user-panel__me btn-transparent"
          title={{i18n "user.avatar.header_title"}}
          type="button"
          {{on "click" this.openProfileMenu}}
        >
          <span class="sidebar-user-panel__avatar">
            <Notifications />
          </span>
          <span class="sidebar-user-panel__names">
            <span class="sidebar-user-panel__name">{{this.name}}</span>
            {{#if this.subtitle}}
              <span
                class="sidebar-user-panel__subtitle"
              >{{this.subtitle}}</span>
            {{/if}}
          </span>
        </button>
        {{#if this.chatIcon}}
          <ul class="sidebar-user-panel__chat">
            <this.chatIcon />
          </ul>
        {{/if}}
        <DButton
          @icon="bell"
          @title="user.notifications"
          class="btn-flat sidebar-user-panel__notifications"
          {{on "click" this.openUserMenu}}
          {{this.registerNotificationsButton}}
        >
          {{#if this.notificationCount}}
            <span class="badge-notification">{{this.notificationCount}}</span>
          {{/if}}
        </DButton>
      {{else}}
        <DButton
          @action={{this.showLogin}}
          @label="log_in"
          class="btn-primary sidebar-user-panel__login"
        />
        <DButton
          @action={{this.showSignup}}
          @label="sign_up"
          class="btn-default sidebar-user-panel__signup"
        />
      {{/if}}
    </div>
  </template>
}
