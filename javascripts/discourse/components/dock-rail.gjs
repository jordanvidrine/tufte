import Component from "@glimmer/component";
import { concat, fn } from "@ember/helper";
import { action, get } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import DMenu from "discourse/float-kit/components/d-menu";
import bodyClass from "discourse/helpers/body-class";
import Composer from "discourse/models/composer";
import { or } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DDropdownMenu from "discourse/ui-kit/d-dropdown-menu";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import { isDockAvailable } from "../lib/dock-available";
import NotificationsBell from "./notifications-bell";

/**
 * @component DockRail
 * A rail along the app frame's end edge, of what can open in the column
 * beside the content: notifications, then the tools the user added from the
 * menu under them (services/dock-rail.js), of a new topic, saved drafts,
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
      .map((tool) => ({ ...tool, added: this.dockRail.has(tool.name) }));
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
  async toggleTool(name, closeMenu) {
    // First, as the menu hangs from the button a new tool pushes down
    await closeMenu();
    this.dockRail.toggle(name);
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
          <DMenu
            @ariaLabel={{i18n (themePrefix "dock_rail.customize")}}
            @icon="plus"
            @identifier="dock-rail-tools"
            @placement="left-start"
            @title={{i18n (themePrefix "dock_rail.customize")}}
            @triggerClass="btn-transparent siderail__item dock-rail__add"
          >
            <:content as |menu|>
              <DDropdownMenu class="dock-rail-tools" as |dropdown|>
                {{#each this.tools key="name" as |tool|}}
                  <dropdown.item>
                    <DButton
                      class={{dConcatClass
                        "btn-transparent dock-rail-tools__item"
                        (concat "--" tool.name)
                      }}
                      @action={{fn this.toggleTool tool.name menu.close}}
                      @ariaPressed={{if tool.added true false}}
                      @icon={{tool.icon}}
                      @translatedLabel={{i18n
                        (themePrefix (concat "dock_rail." tool.name))
                      }}
                    >
                      {{#if tool.added}}
                        {{dIcon "check" class="dock-rail-tools__check"}}
                      {{/if}}
                    </DButton>
                  </dropdown.item>
                {{/each}}
              </DDropdownMenu>
            </:content>
          </DMenu>
        {{/if}}
      </nav>
    {{/if}}
  </template>
}
