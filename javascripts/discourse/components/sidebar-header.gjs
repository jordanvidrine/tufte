import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { schedule } from "@ember/runloop";
import { service } from "@ember/service";
import DSegmentedControl from "discourse/components/d-segmented-control";
import HomeLogo from "discourse/components/header/home-logo";
import DMenu from "discourse/float-kit/components/d-menu";
import { bind } from "discourse/lib/decorators";
import getURL from "discourse/lib/get-url";
import { MAIN_PANEL } from "discourse/lib/sidebar/panels";
import DButton from "discourse/ui-kit/d-button";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import SidebarSearch from "./sidebar-search";

// Panel keys registered by the chat and Discourse AI plugins.
const CHAT_PANEL = "chat";
const AI_PANEL = "ai-conversations";
const AI_CONVERSATIONS_URL = "/discourse-ai/ai-bot/conversations";

const FORUM = "forum";
const CHAT = "chat";
const ASK = "ask";

/**
 * @component SidebarHeader
 * The top of the full-height sidebar: a collapse button and the site logo,
 * with the messages and new-topic buttons beside them, a search bar that
 * opens core's search in a menu, and a Forum / Chat / Ask switch between the
 * sidebar's panels.
 */
export default class SidebarHeader extends Component {
  @service appEvents;
  @service composer;
  @service currentUser;
  @service discovery;
  @service navigationMenu;
  @service router;
  @service search;
  @service sidebarState;
  @service site;
  @service siteSettings;

  /** The search menu's API, once its trigger is rendered. */
  searchMenu = null;

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this.onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this.onKeyboardTrigger);
    });
  }

  // Core's search shortcut (/) is answered by its header search field, which
  // is not rendered here; it opens the search menu instead, whose field
  // takes focus on its own.
  @bind
  onKeyboardTrigger({ type, event }) {
    if (type !== "search" || !this.searchMenu) {
      return;
    }

    event?.preventDefault();

    if (this.searchMenu.expanded) {
      this.search.focusSearchInput();
    } else {
      this.searchMenu.show();
    }
  }

  @action
  registerSearchMenu(api) {
    this.searchMenu = api;
  }

  get chat() {
    return getOwner(this).lookup("service:chat");
  }

  // The same icon core's header toggle shows.
  get sidebarIcon() {
    return this.navigationMenu.isDesktopDropdownMode
      ? "discourse-sidebar"
      : "bars";
  }

  // Through core's header, which owns the sidebar's toggling and animation;
  // the reopen button takes over at the top left once the sidebar is
  // collapsed, so focus moves there.
  @action
  collapseSidebar() {
    this.appEvents.trigger("header:keyboard-trigger", { type: "hamburger" });
    schedule("afterRender", () => {
      document.querySelector(".sidebar-reopen")?.focus();
    });
  }

  // Same conditions as core's header search field.
  get showSearch() {
    return (
      this.site.can_search &&
      this.search.searchExperience === "search_field" &&
      (!this.siteSettings.login_required || this.currentUser)
    );
  }

  get chatPanel() {
    return this.sidebarState.panels.find((panel) => panel.key === CHAT_PANEL);
  }

  get showChat() {
    return !!this.chatPanel && !!this.chat?.userCanChat;
  }

  get showAsk() {
    return (
      this.siteSettings.ai_bot_enabled &&
      this.sidebarState.panels.some((panel) => panel.key === AI_PANEL)
    );
  }

  get showPanels() {
    return this.showChat || this.showAsk;
  }

  get segments() {
    const items = [
      {
        value: FORUM,
        label: i18n(themePrefix("sidebar_header.forum")),
        icon: "house",
      },
    ];

    if (this.showChat) {
      items.push({
        value: CHAT,
        label: i18n(themePrefix("sidebar_header.chat")),
        icon: "d-chat",
      });
    }

    if (this.showAsk) {
      items.push({
        value: ASK,
        label: i18n(themePrefix("sidebar_header.ask")),
        icon: "discourse-sparkles",
      });
    }

    return items;
  }

  /** Which segment the sidebar's current panel belongs to. */
  get current() {
    switch (this.sidebarState.currentPanelKey) {
      case CHAT_PANEL:
        return CHAT;
      case AI_PANEL:
        return ASK;
      default:
        return FORUM;
    }
  }

  get messagesHref() {
    return getURL(`/u/${this.currentUser.username_lower}/messages`);
  }

  get unreadMessagesCount() {
    return this.currentUser.new_personal_messages_notifications_count;
  }

  // Like core's panel switch buttons: remember where this panel was, go to
  // the other panel's last place, then show it. Chat and Discourse AI claim
  // their panels from their own routes, so the Ask panel is left to the
  // plugin and the chat one only confirmed.
  @action
  async select(value) {
    if (value === this.current) {
      return;
    }

    this.sidebarState.currentPanel.lastKnownURL = this.router.currentURL;

    let destination;
    let panelKey;

    if (value === CHAT) {
      destination = this.chatPanel.switchButtonDefaultUrl;
      panelKey = CHAT_PANEL;
    } else if (value === ASK) {
      destination = AI_CONVERSATIONS_URL;
    } else {
      const mainPanel = this.sidebarState.panels.find(
        (panel) => panel.key === MAIN_PANEL
      );
      destination = mainPanel?.switchButtonDefaultUrl || "/";
      panelKey = MAIN_PANEL;
    }

    try {
      await this.router.transitionTo(destination).followRedirects();
      if (panelKey) {
        this.sidebarState.setPanel(panelKey);
      }
    } catch (e) {
      if (e.name !== "TransitionAborted") {
        throw e;
      }
    }
  }

  @action
  newTopic() {
    this.composer.openNewTopic({ category: this.discovery.category });
  }

  <template>
    <div class="sidebar-header">
      <div class="sidebar-header__brand">
        <DButton
          @action={{this.collapseSidebar}}
          @icon={{this.sidebarIcon}}
          @title="sidebar.title"
          aria-controls="d-sidebar"
          aria-expanded="true"
          class="btn-transparent sidebar-header__toggle"
        />

        <HomeLogo @minimized={{false}} />

        {{#if this.currentUser}}
          <div class="sidebar-header__actions">
            <DButton
              @href={{this.messagesHref}}
              @icon="envelope"
              @translatedTitle={{i18n (themePrefix "sidebar_header.messages")}}
              class="btn-transparent sidebar-header__messages"
            >
              {{#if this.unreadMessagesCount}}
                <span
                  class="badge-notification"
                >{{this.unreadMessagesCount}}</span>
              {{/if}}
            </DButton>

            {{#if this.currentUser.can_create_topic}}
              <DButton
                @action={{this.newTopic}}
                @icon="far-pen-to-square"
                @translatedTitle={{i18n
                  (themePrefix "sidebar_header.new_topic")
                }}
                class="btn-transparent sidebar-header__new-topic"
              />
            {{/if}}
          </div>
        {{/if}}
      </div>

      {{#if this.showSearch}}
        {{! A search bar that opens core's search in a menu }}
        <DMenu
          @ariaLabel={{i18n (themePrefix "sidebar_header.search")}}
          @component={{SidebarSearch}}
          @contentClass="sidebar-search-menu"
          @identifier="sidebar-search"
          @maxWidth={{720}}
          @modalForMobile={{true}}
          @onRegisterApi={{this.registerSearchMenu}}
          @placement="bottom-start"
          @triggerClass="btn-transparent sidebar-header__search"
        >
          <:trigger>
            {{dIcon "magnifying-glass"}}
            <span class="sidebar-header__search-label">
              {{i18n (themePrefix "sidebar_header.search")}}
            </span>
            <kbd class="sidebar-header__search-kbd" aria-hidden="true">/</kbd>
          </:trigger>
        </DMenu>
      {{/if}}

      {{#if this.showPanels}}
        <DSegmentedControl
          class="sidebar-header__panels --full-width"
          @items={{this.segments}}
          @name="sidebar-header-panel"
          @onSelect={{this.select}}
          @translatedLabel={{i18n (themePrefix "sidebar_header.panels_label")}}
          @value={{this.current}}
        />
      {{/if}}
    </div>
  </template>
}
