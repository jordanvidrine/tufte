import Component from "@glimmer/component";
import { action } from "@ember/object";
import { schedule } from "@ember/runloop";
import { service } from "@ember/service";
import HomeLogo from "discourse/components/header/home-logo";
import getURL from "discourse/lib/get-url";
import discourseLater from "discourse/lib/later";
import { or } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";

const AI_CONVERSATIONS_INPUT_ID = "ai-bot-conversations-input";
const AI_CONVERSATIONS_ROUTE = "discourse-ai-bot-conversations";

/**
 * @component SidebarHeader
 * The top of the full-height sidebar: the site logo, then the collapse,
 * messages and new-topic buttons. In the AI bot's place, new topic starts a
 * conversation instead, as the AI bot's new question button does, which the
 * siderail hides. Search is in the bars over the content, and the search
 * shortcut opens it on pages without one (search-shortcut.gjs).
 */
export default class SidebarHeader extends Component {
  @service appEvents;
  @service composer;
  @service currentUser;
  @service discovery;
  @service router;
  @service siderail;

  get messagesHref() {
    return getURL(`/u/${this.currentUser.username_lower}/messages`);
  }

  get isAi() {
    return this.siderail.mode === "ai";
  }

  get newTopicTitle() {
    return this.isAi
      ? i18n("discourse_ai.ai_bot.conversations.new")
      : i18n(themePrefix("sidebar_header.new_topic"));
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
    if (this.isAi) {
      this.#newConversation();
      return;
    }
    this.composer.openNewTopic({ category: this.discovery.category });
  }

  // As the AI bot's own button, and the question box takes focus
  async #newConversation() {
    this.appEvents.trigger("discourse-ai:new-conversation-btn-clicked");

    if (this.router.currentRouteName !== AI_CONVERSATIONS_ROUTE) {
      await this.router.transitionTo(AI_CONVERSATIONS_ROUTE);
    }

    schedule("afterRender", () => this.#focusQuestionBox());
  }

  // The box is disabled while its page loads, which focus can't reach, and
  // may stay so (no credit left): it is given up on after a while
  #focusQuestionBox() {
    const input = document.getElementById(AI_CONVERSATIONS_INPUT_ID);
    if (!input?.disabled) {
      input?.focus();
      return;
    }

    const observer = new MutationObserver(() => {
      if (!input.disabled) {
        observer.disconnect();
        input.focus();
      }
    });
    observer.observe(input, { attributeFilter: ["disabled"] });
    discourseLater(() => observer.disconnect(), 5000);
  }

  <template>
    <div class="sidebar-header">
      <div class="sidebar-header__brand">
        <HomeLogo @minimized={{false}} />

        <div class="sidebar-header__actions">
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

            {{#if (or this.isAi this.currentUser.can_create_topic)}}
              <DButton
                @action={{this.newTopic}}
                @icon="far-pen-to-square"
                @translatedTitle={{this.newTopicTitle}}
                class="btn-transparent sidebar-header__new-topic"
              />
            {{/if}}
          {{/if}}
        </div>
      </div>
    </div>
  </template>
}
