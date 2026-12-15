import Component from "@glimmer/component";
import { concat, fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action, get } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import bodyClass from "discourse/helpers/body-class";
import Composer from "discourse/models/composer";
import { eq, or } from "discourse/truth-helpers";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import { isDockAvailable } from "../lib/dock-available";
import NotificationsBell from "./notifications-bell";

/**
 * @component DockRail
 * A rail along the app frame's end edge, of what can open in the column
 * beside the content: notifications, a new topic, saved drafts, chat,
 * bookmarks, assignments and boards. Each opens its card, or closes it when
 * it's the one open. While a draft is in progress, new topic stands in for
 * core's minimized composer, which dock-rail.scss hides, and is marked with a
 * dot while the draft is put away.
 */
export default class DockRail extends Component {
  @service chatDock;
  @service composer;
  @service composerDock;
  @service currentUser;
  @service discovery;
  @service notificationsDock;

  constructor() {
    super(...arguments);
    this.notificationsDock.loadAssigns();
    this.notificationsDock.loadBookmarks();
  }

  get available() {
    return isDockAvailable(getOwner(this));
  }

  // A draft the composer would dock with, open or minimized
  get hasDraft() {
    const state = get(this.composer, "model.composeState");
    return (
      this.composerDock.preference.enabled &&
      this.composerDock.available &&
      [Composer.OPEN, Composer.SAVING, Composer.DRAFT].includes(state)
    );
  }

  get items() {
    return [
      // Its own button, with the unread count (notifications-bell.gjs)
      { name: "notifications", show: !!this.currentUser },
      {
        name: "new_topic",
        icon: "far-pen-to-square",
        open: this.composerDock.docked,
        label:
          this.hasDraft &&
          (!this.composerDock.docked || !this.currentUser?.can_create_topic)
            ? "resume_draft"
            : "new_topic",
        pending: this.hasDraft && !this.composerDock.docked,
        // Also for a draft of a user who can only reply: core's minimized
        // composer is hidden while there's a draft
        show: this.hasDraft || !!this.currentUser?.can_create_topic,
      },
      // Under new topic, where a minimized draft is found again
      {
        name: "drafts",
        icon: "pencil",
        open: this.notificationsDock.draftsShown,
        show: this.notificationsDock.draftsAvailable,
      },
      {
        name: "chat",
        icon: "d-chat",
        open: this.chatDock.docked,
        show: this.chatDock.available,
      },
      {
        name: "bookmarks",
        icon: "bookmark",
        open: this.notificationsDock.bookmarksShown,
        show: this.notificationsDock.bookmarksAvailable,
      },
      {
        name: "assigns",
        icon: "user-plus",
        open: this.notificationsDock.assignsShown,
        show: this.notificationsDock.assignsAvailable,
      },
      {
        name: "boards",
        icon: "table-columns",
        open: this.notificationsDock.boardsShown,
        show: this.notificationsDock.boardsAvailable,
      },
    ].filter((item) => item.show);
  }

  @action
  toggle(item) {
    if (item.name === "chat") {
      this.chatDock.toggle();
    } else if (item.name === "bookmarks") {
      this.notificationsDock.show("bookmarks");
    } else if (item.name === "assigns") {
      this.notificationsDock.show("assigns");
    } else if (item.name === "drafts") {
      this.notificationsDock.show("drafts");
    } else if (item.name === "boards") {
      this.notificationsDock.show("boards");
    } else if (item.name === "new_topic") {
      if (this.composerDock.docked) {
        this.composerDock.yieldCard();
      } else if (this.hasDraft) {
        this.composer.openIfDraft();
      } else {
        this.composer.openNewTopic({ category: this.discovery.category });
      }
    }
  }

  <template>
    {{#if this.available}}
      {{bodyClass "has-dock-rail"}}
      {{#if this.hasDraft}}
        {{bodyClass "has-rail-draft"}}
      {{/if}}
      <nav
        class="dock-rail"
        aria-label={{i18n (themePrefix "dock_rail.label")}}
      >
        {{#each this.items as |item|}}
          {{#if (eq item.name "notifications")}}
            <NotificationsBell
              class="siderail__item dock-rail__item --notifications"
            />
          {{else}}
            <button
              aria-pressed={{if item.open "true" "false"}}
              class={{dConcatClass
                "btn btn-icon no-text btn-transparent siderail__item dock-rail__item"
                (concat "--" item.name)
                (if item.open "is-active")
              }}
              title={{i18n
                (themePrefix (concat "dock_rail." (or item.label item.name)))
              }}
              type="button"
              {{on "click" (fn this.toggle item)}}
            >
              {{dIcon item.icon}}
              {{#if item.pending}}
                <span class="siderail__dot"></span>
              {{/if}}
            </button>
          {{/if}}
        {{/each}}
      </nav>
    {{/if}}
  </template>
}
