import Component from "@glimmer/component";
import { action } from "@ember/object";
import { schedule } from "@ember/runloop";
import { service } from "@ember/service";
import HomeLogo from "discourse/components/header/home-logo";
import getURL from "discourse/lib/get-url";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SearchButton from "./search-button";

/**
 * @component SidebarHeader
 * The top of the full-height sidebar: the site logo, then the search,
 * collapse, messages and new-topic buttons. The stylesheet hides search on
 * lists and topics, where the bar over the content has it, and admin pages
 * leave it out for their own.
 */
export default class SidebarHeader extends Component {
  @service appEvents;
  @service composer;
  @service currentUser;
  @service discovery;
  @service router;

  // The admin sidebar has its own search, which this one would only repeat
  get showSearch() {
    return !this.router.currentRouteName?.startsWith("admin");
  }

  get messagesHref() {
    return getURL(`/u/${this.currentUser.username_lower}/messages`);
  }

  get unreadMessagesCount() {
    return this.currentUser.new_personal_messages_notifications_count;
  }

  // Core's header owns the sidebar toggle. Once collapsed, the reopen button
  // replaces this one, so focus moves there.
  @action
  collapseSidebar() {
    this.appEvents.trigger("header:keyboard-trigger", { type: "hamburger" });
    schedule("afterRender", () => {
      document.querySelector(".sidebar-reopen")?.focus();
    });
  }

  @action
  newTopic() {
    this.composer.openNewTopic({ category: this.discovery.category });
  }

  <template>
    <div class="sidebar-header">
      <div class="sidebar-header__brand">
        <HomeLogo @minimized={{false}} />

        <div class="sidebar-header__actions">
          {{#if this.showSearch}}
            <SearchButton
              @placement="bottom-start"
              class="btn-transparent sidebar-header__search"
            />
          {{/if}}

          <DButton
            @action={{this.collapseSidebar}}
            @icon="tufte-sidebar"
            @title="sidebar.title"
            aria-controls="d-sidebar"
            aria-expanded="true"
            class="btn-transparent sidebar-header__toggle"
          />

          {{#if this.currentUser}}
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
          {{/if}}
        </div>
      </div>
    </div>
  </template>
}
