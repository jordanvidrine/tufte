import Component from "@glimmer/component";
import { concat, fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import bodyClass from "discourse/helpers/body-class";
import { wantsNewWindow } from "discourse/lib/intercept-click";
import optionalService from "discourse/lib/optional-service";
import DiscourseURL from "discourse/lib/url";
import { and, eq, gte } from "discourse/truth-helpers";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import ChristmasButton from "./christmas-button";

/**
 * @component Siderail
 * A rail of places along the app frame's start edge: home, chat, live
 * rooms, the AI bot, messages and, for staff, admin. The sidebar follows the
 * place (tufte.gjs, siderail.scss): chat's panel for chat, the rooms alone for
 * live rooms, the forum's sections elsewhere. Chat carries its unread
 * indicator, and messages their count.
 */
export default class Siderail extends Component {
  @service chatDock;
  @service siderail;
  @service topicSplit;
  @optionalService chatStateManager;

  get items() {
    const rail = this.siderail;
    return [
      { mode: "home", icon: "house", href: rail.homeUrl, show: true },
      {
        mode: "chat",
        icon: "d-chat",
        href: rail.chatUrl,
        show: rail.showChat,
      },
      {
        mode: "live",
        icon: "microphone-lines",
        href: rail.liveUrl,
        show: !!rail.liveUrl,
      },
      { mode: "ai", icon: "robot", href: rail.aiUrl, show: rail.showAi },
      {
        mode: "messages",
        icon: "envelope",
        href: rail.messagesUrl,
        show: true,
      },
      {
        mode: "admin",
        icon: "wrench",
        href: rail.adminUrl,
        show: rail.showAdmin,
      },
    ]
      .filter((item) => item.show)
      .map((item) => ({ ...item, label: this.#label(item.mode) }));
  }

  get activeIndex() {
    return this.items.findIndex((item) => item.mode === this.siderail.mode);
  }

  // Places the card that slides between the places (siderail.scss)
  get indicatorStyle() {
    return trustHTML(`--siderail-active-index: ${this.activeIndex}`);
  }

  // Links, so a place opens in a new tab as links do. Chat opens full page,
  // unless a topic is in the column, which it opens beside (topic-split.js),
  // or another card closed it in the column, where it goes back.
  @action
  go(item, event) {
    if (wantsNewWindow(event)) {
      return;
    }
    event.preventDefault();

    if (item.mode === "chat" && this.chatDock.inContent) {
      return;
    }
    if (item.mode === "chat" && !this.topicSplit.fitsChat) {
      if (this.chatDock.displaced && this.chatDock.available) {
        this.chatDock.bringBack();
        return;
      }
      this.chatStateManager?.prefersFullPage();
    }
    DiscourseURL.routeTo(item.href);
  }

  // Named with any count its badge shows, which would otherwise be its name
  #label(mode) {
    const place = i18n(themePrefix(`siderail.${mode}`));
    const count =
      mode === "chat"
        ? this.siderail.chatBadge?.count
        : mode === "messages"
          ? this.siderail.unreadMessagesCount
          : 0;
    return count
      ? i18n(themePrefix("siderail.with_count"), { place, count })
      : place;
  }

  <template>
    {{#if this.siderail.active}}
      {{bodyClass "has-siderail"}}
      {{bodyClass (concat "siderail-mode-" this.siderail.mode)}}
      {{#if this.siderail.liveUrl}}
        {{bodyClass "siderail-has-live"}}
      {{/if}}
      <nav class="siderail" aria-label={{i18n (themePrefix "siderail.label")}}>
        {{#if (gte this.activeIndex 0)}}
          <span class="siderail__indicator" style={{this.indicatorStyle}} />
        {{/if}}
        {{#each this.items as |item|}}
          <a
            class={{dConcatClass
              "btn btn-icon no-text btn-transparent siderail__item"
              (if (eq item.mode this.siderail.mode) "is-active")
            }}
            href={{item.href}}
            title={{item.label}}
            aria-current={{if (eq item.mode this.siderail.mode) "page"}}
            aria-label={{item.label}}
            {{on "click" (fn this.go item)}}
          >
            {{dIcon item.icon}}
            {{#if (eq item.mode "chat")}}
              {{#if this.siderail.chatBadge.count}}
                <span
                  class="badge-notification"
                >{{this.siderail.chatBadge.count}}</span>
              {{else if this.siderail.chatBadge.dot}}
                <span class="siderail__dot"></span>
              {{/if}}
            {{else if
              (and (eq item.mode "messages") this.siderail.unreadMessagesCount)
            }}
              <span
                class="badge-notification"
              >{{this.siderail.unreadMessagesCount}}</span>
            {{/if}}
          </a>
        {{/each}}
        <div class="siderail__foot">
          <ChristmasButton />
        </div>
      </nav>
    {{/if}}
  </template>
}
