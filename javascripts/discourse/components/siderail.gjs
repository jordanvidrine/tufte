import Component from "@glimmer/component";
import { concat, fn } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import bodyClass from "discourse/helpers/body-class";
import optionalService from "discourse/lib/optional-service";
import DiscourseURL from "discourse/lib/url";
import { eq, gte } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import { i18n } from "discourse-i18n";

/**
 * @component Siderail
 * A rail of places along the app frame's start edge: home, chat, direct
 * messages, the AI bot, messages and, for staff, admin. The sidebar follows
 * the place (basic.gjs, siderail.scss): the forum's sections, chat's
 * channels, or its direct messages.
 */
export default class Siderail extends Component {
  @service siderail;
  @optionalService chatStateManager;

  get items() {
    const rail = this.siderail;
    return [
      { mode: "home", icon: "house", href: rail.homeUrl, show: true },
      {
        mode: "chat",
        icon: "hashtag",
        href: rail.chatUrl,
        show: rail.showChat,
      },
      {
        mode: "dms",
        icon: "comments",
        href: rail.dmsUrl,
        show: rail.showChat,
      },
      { mode: "ai", icon: "discobot", href: rail.aiUrl, show: rail.showAi },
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
    ].filter((item) => item.show);
  }

  get activeIndex() {
    return this.items.findIndex((item) => item.mode === this.siderail.mode);
  }

  // Places the card that slides between the places (siderail.scss)
  get indicatorStyle() {
    return trustHTML(`--siderail-active-index: ${this.activeIndex}`);
  }

  // Chat would otherwise open in its drawer, for those who prefer it
  @action
  go(item) {
    if (item.mode === "chat" || item.mode === "dms") {
      this.chatStateManager?.prefersFullPage();
    }
    DiscourseURL.routeTo(item.href);
  }

  <template>
    {{#if this.siderail.active}}
      {{bodyClass "has-siderail"}}
      {{bodyClass (concat "siderail-mode-" this.siderail.mode)}}
      <nav class="siderail" aria-label={{i18n (themePrefix "siderail.label")}}>
        {{#if (gte this.activeIndex 0)}}
          <span class="siderail__indicator" style={{this.indicatorStyle}} />
        {{/if}}
        {{#each this.items as |item|}}
          <DButton
            class={{dConcatClass
              "btn-transparent siderail__item"
              (if (eq item.mode this.siderail.mode) "is-active")
            }}
            @action={{fn this.go item}}
            @icon={{item.icon}}
            @translatedTitle={{i18n
              (themePrefix (concat "siderail." item.mode))
            }}
            aria-current={{if (eq item.mode this.siderail.mode) "page"}}
          />
        {{/each}}
      </nav>
    {{/if}}
  </template>
}
