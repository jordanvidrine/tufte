import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import Notifications from "discourse/components/header/user-dropdown/notifications";
import InterfaceColorSelector from "discourse/components/interface-color-selector";
import LanguageSwitcher from "discourse/components/language-switcher";
import { languageSwitcherEnabled } from "discourse/lib/content-localization";
import { bind } from "discourse/lib/decorators";
import { or } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { isAppFrame } from "../lib/app-frame";
import ProfileMenuPopover from "./profile-menu-popover";
import UserMenuPopover from "./user-menu-popover";

/**
 * @component UserPanel
 * The panel at the foot of the sidebar: the profile menu behind your name
 * and, where the notifications column has no room, notifications behind
 * the bell (the dock rail has it otherwise).
 * Signed-out visitors get log in and sign up, where the site takes them.
 * Core's color and language selectors are here while their own places, the
 * sidebar's footer and the header, are hidden.
 */
export default class UserPanel extends Component {
  @service appEvents;
  @service currentUser;
  @service header;
  @service interfaceColor;
  @service menu;
  @service activityDock;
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

  get name() {
    return (
      (this.siteSettings.enable_names && this.currentUser.name?.trim()) ||
      this.currentUser.username
    );
  }

  get subtitle() {
    const { status, username } = this.currentUser;
    if (status?.description) {
      return status.description;
    }
    return this.name.toLowerCase() === username.toLowerCase() ? "" : username;
  }

  get canSignUp() {
    return getOwner(this).lookup("controller:application").canSignUp;
  }

  get showColorSelector() {
    return (
      this.interfaceColor.selectorAvailableInSidebar ||
      (this.interfaceColor.selectorAvailableInHeader &&
        isAppFrame(getOwner(this)))
    );
  }

  // As core's header decides (header/icons.gjs)
  get showLanguageSwitcher() {
    if (
      !isAppFrame(getOwner(this)) ||
      !languageSwitcherEnabled(this.siteSettings)
    ) {
      return false;
    }
    const shownTo = this.siteSettings.content_localization_language_switcher;
    return shownTo === "all" || (shownTo === "anonymous" && !this.currentUser);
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
        {{#unless this.activityDock.available}}
          <DButton
            @icon="bell"
            @title="user.notifications"
            class="btn-flat sidebar-user-panel__notifications"
            {{on "click" this.openUserMenu}}
            {{this.registerNotificationsButton}}
          >
            {{#if this.activityDock.count}}
              <span
                class="badge-notification"
              >{{this.activityDock.count}}</span>
            {{/if}}
          </DButton>
        {{/unless}}
      {{else}}
        <DButton
          @action={{this.showLogin}}
          @label="log_in"
          class="btn-primary sidebar-user-panel__login"
        />
        {{#if this.canSignUp}}
          <DButton
            @action={{this.showSignup}}
            @label="sign_up"
            class="btn-default sidebar-user-panel__signup"
          />
        {{/if}}
      {{/if}}
      {{#if (or this.showColorSelector this.showLanguageSwitcher)}}
        <div class="sidebar-user-panel__controls">
          {{#if this.showLanguageSwitcher}}
            <LanguageSwitcher />
          {{/if}}
          {{#if this.showColorSelector}}
            <InterfaceColorSelector />
          {{/if}}
        </div>
      {{/if}}
    </div>
  </template>
}
