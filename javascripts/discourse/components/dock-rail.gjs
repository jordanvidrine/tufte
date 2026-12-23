import Component from "@glimmer/component";
import { concat, fn, hash } from "@ember/helper";
import { action, get } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import bodyClass from "discourse/helpers/body-class";
import Composer from "discourse/models/composer";
import { gte, or } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import DSelect from "discourse/ui-kit/select/d-select";
import { i18n } from "discourse-i18n";
import { isDockAvailable } from "../lib/dock-available";
import NotificationsBell from "./notifications-bell";

/**
 * @component DockRail
 * A rail along the app frame's end edge, of what can open in the column
 * beside the content: notifications, then the tools the user added from the
 * menu at its foot (services/dock-rail.js), of a new topic, saved drafts,
 * chat, bookmarks, assignments and boards. Each opens its card, or closes it
 * when it's the one open. While a draft is in progress, new topic stands in
 * for core's minimized composer, which dock-rail.scss hides, and is marked
 * with a dot while the draft is put away.
 */
export default class DockRail extends Component {
  @service activityDock;
  @service chatDock;
  @service composer;
  @service composerDock;
  @service currentUser;
  @service discovery;
  @service dockRail;

  get available() {
    return isDockAvailable(getOwner(this));
  }

  get hasDraft() {
    const state = get(this.composer, "model.composeState");
    return (
      this.composerDock.preference.enabled &&
      this.composerDock.available &&
      [Composer.OPEN, Composer.SAVING, Composer.DRAFT].includes(state)
    );
  }

  /** What the user can put on the rail, as its menu lists them. */
  get tools() {
    return [
      {
        name: "new_topic",
        icon: "far-pen-to-square",
        show: !!this.currentUser?.can_create_topic,
      },
      {
        name: "drafts",
        icon: "pencil",
        open: this.activityDock.draftsShown,
        show: this.activityDock.draftsAvailable,
      },
      {
        name: "chat",
        icon: "d-chat",
        open: this.chatDock.docked,
        show: this.chatDock.offered,
      },
      {
        name: "bookmarks",
        icon: "bookmark",
        open: this.activityDock.bookmarksShown,
        show: this.activityDock.bookmarksAvailable,
      },
      {
        name: "assigns",
        icon: "user-plus",
        open: this.activityDock.assignsShown,
        show: this.activityDock.assignsAvailable,
      },
      {
        name: "boards",
        icon: "table-columns",
        open: this.activityDock.boardsShown,
        show: this.activityDock.boardsAvailable,
      },
    ]
      .filter((tool) => tool.show)
      .map((tool) => ({
        ...tool,
        label: i18n(themePrefix(`dock_rail.${tool.name}`)),
      }));
  }

  get pickedTools() {
    return this.dockRail.tools.filter((name) =>
      this.tools.some((tool) => tool.name === name)
    );
  }

  get items() {
    const names = [...this.dockRail.tools];
    // Also when it wasn't added, and for a user who can only reply: core's
    // minimized composer is hidden while there's a draft
    if (this.hasDraft && !names.includes("new_topic")) {
      names.push("new_topic");
    }
    return names
      .map((name) =>
        name === "new_topic"
          ? this.#newTopicItem
          : this.tools.find((tool) => tool.name === name)
      )
      .filter(Boolean);
  }

  // Notifications come first
  get activeIndex() {
    return this.activityDock.notificationsShown
      ? 0
      : this.items.findIndex((item) => item.open) + 1 || -1;
  }

  // Places the card that slides between the tools, as between the siderail's
  // places (siderail.scss)
  get indicatorStyle() {
    return trustHTML(`--siderail-active-index: ${this.activeIndex}`);
  }

  get #newTopicItem() {
    const canCreate = !!this.currentUser?.can_create_topic;
    if (!canCreate && !this.hasDraft) {
      return null;
    }
    const open = this.composerDock.docked;
    return {
      name: "new_topic",
      icon: "far-pen-to-square",
      open,
      label:
        this.hasDraft && (!open || !canCreate) ? "resume_draft" : "new_topic",
      pending: this.hasDraft && !open,
    };
  }

  @action
  open(item) {
    if (item.name === "chat") {
      this.chatDock.toggle();
    } else if (item.name === "new_topic") {
      if (this.composerDock.docked) {
        this.composerDock.yieldCard();
      } else if (this.hasDraft) {
        this.composer.openIfDraft();
      } else {
        this.composer.openNewTopic({ category: this.discovery.category });
      }
    } else {
      this.activityDock.show(item.name);
    }
  }

  @action
  pickTools(names) {
    this.dockRail.pick(
      names,
      this.tools.map((tool) => tool.name)
    );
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
        {{#if (gte this.activeIndex 0)}}
          <span class="siderail__indicator" style={{this.indicatorStyle}} />
        {{/if}}
        {{! With the unread count }}
        <NotificationsBell
          class="siderail__item dock-rail__item --notifications"
        />
        {{#each this.items key="name" as |item|}}
          {{#let
            (i18n (themePrefix (concat "dock_rail." (or item.label item.name))))
            as |label|
          }}
            <DButton
              class={{dConcatClass
                "btn-transparent siderail__item dock-rail__item"
                (concat "--" item.name)
                (if item.open "is-active")
              }}
              @action={{fn this.open item}}
              @ariaPressed={{if item.open true false}}
              @icon={{item.icon}}
              @translatedAriaLabel={{label}}
              @translatedTitle={{label}}
            >
              {{#if item.pending}}
                <span class="siderail__dot"></span>
              {{/if}}
            </DButton>
          {{/let}}
        {{/each}}
        {{#if this.currentUser}}
          {{! Only the icon: what's picked shows on the rail }}
          <DSelect
            class="dock-rail__add"
            @contentClass="dock-rail-tools"
            @icon="plus"
            @iconField="icon"
            @identifier="dock-rail-tools"
            @labelField="label"
            @maxVisibleChips={{0}}
            @multiple={{true}}
            @onChange={{this.pickTools}}
            @options={{this.tools}}
            @placement="left-end"
            @showCaret={{false}}
            @texts={{hash
              ariaLabel=(i18n (themePrefix "dock_rail.customize"))
              compactCount=""
              placeholder=""
            }}
            @value={{this.pickedTools}}
            @valueField="name"
            @variant="static"
            title={{i18n (themePrefix "dock_rail.customize")}}
          />
        {{/if}}
      </nav>
    {{/if}}
  </template>
}
