import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import Notifications from "discourse/components/header/user-dropdown/notifications";
import InterfaceColorSelector from "discourse/components/interface-color-selector";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import ProfileMenuPopover from "./profile-menu-popover";
import UserMenuPopover from "./user-menu-popover";

/**
 * @component UserPanel
 * The panel at the foot of the sidebar: who you are, with the profile menu
 * behind your name and notifications behind the bell. Signed-out visitors get
 * log in and sign up buttons instead. Core's light and dark switch, which
 * lives in the sidebar footer this panel replaces, sits by the bell.
 *
 * Ported from the Concord theme's user panel.
 */
export default class UserPanel extends Component {
  @service appEvents;
  @service currentUser;
  @service header;
  @service interfaceColor;
  @service menu;
  @service site;
  @service siteSettings;

  /** @type {HTMLElement | null} */
  notificationsButton = null;

  registerNotificationsButton = modifier((element) => {
    this.notificationsButton = element;
    return () => (this.notificationsButton = null);
  });

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this.onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this.onKeyboardTrigger);
    });
  }

  // Display name over username, as in a chat app, so the username isn't said
  // twice; with no display name, the username stands alone.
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

  // Core's user menu shortcut (p) toggles the menu in the header, where the
  // avatar is hidden while this panel is on screen. Core has already handled
  // the event by now, so its menu is closed again and the bell's opened.
  // Left alone when the bell isn't visible (mobile slide-in, collapsed
  // sidebar), where the header's own menu is the right one.
  @bind
  onKeyboardTrigger({ type }) {
    if (
      type !== "user" ||
      this.site.mobileView ||
      this.site.narrowDesktopView ||
      !this.notificationsButton?.offsetParent
    ) {
      return;
    }

    this.header.userVisible = false;
    this.notificationsButton.click();
  }

  @action
  openUserMenu(event) {
    this.menu.show(event.currentTarget, {
      identifier: "sidebar-user-menu",
      component: UserMenuPopover,
      placement: "top-start",
      modalForMobile: true,
    });
  }

  @action
  openProfileMenu(event) {
    this.menu.show(event.currentTarget, {
      identifier: "sidebar-profile-menu",
      component: ProfileMenuPopover,
      placement: "top-end",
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
        {{#if this.interfaceColor.selectorAvailableInSidebar}}
          <InterfaceColorSelector />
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
