import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import UserMenu from "discourse/components/user-menu/menu";
import bodyClass from "discourse/helpers/body-class";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import { i18n } from "discourse-i18n";
import { slideOut } from "../lib/dock-ghost";
import AssignsColumn from "./assigns-column";
import BoardsDockColumn from "./boards-dock-column";
import BookmarksColumn from "./bookmarks-column";
import DraftsColumn from "./drafts-column";

/**
 * @component ActivityDock
 * Core's user menu in a card after the content, opened from the dock rail's
 * bell (notifications-bell.gjs) or the user menu's shortcut, or core's
 * user's bookmarks, drafts or assigned topics, or boards, opened from the
 * rail. It stays open as items are followed.
 */
export default class ActivityDock extends Component {
  @service appEvents;
  @service header;
  @service activityDock;
  @service dockBoards;

  slideOutOnLeave = modifier(
    (element) => () => slideOut(element.cloneNode(true), "--dock-column-width")
  );

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this._onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this._onKeyboardTrigger);
    });
  }

  @action
  close() {
    this.activityDock.close();
  }

  // Core closes its menu as an item is followed; the column stays
  @action
  keepOpen() {}

  // Core has already opened the hidden header's user menu; open the column
  @bind
  _onKeyboardTrigger({ type }) {
    if (type !== "user" || !this.activityDock.available) {
      return;
    }
    this.header.userVisible = false;
    this.activityDock.toggle();
  }

  get showsBoard() {
    return this.activityDock.boardsShown && !!this.dockBoards.boardId;
  }

  get title() {
    switch (this.activityDock.view) {
      case "bookmarks":
        return i18n("user.bookmarks");
      case "drafts":
        return i18n("user_action_groups.15");
      case "assigns":
        return i18n(themePrefix("dock_rail.assigns"));
      case "boards":
        return (
          this.dockBoards.model?.board.unicode_name ??
          i18n(themePrefix("dock_rail.boards"))
        );
      default:
        return i18n("user.notifications");
    }
  }

  <template>
    {{#if this.activityDock.docked}}
      {{bodyClass "has-docked-activity"}}
      <aside
        aria-label={{this.title}}
        class="activity-dock"
        {{this.slideOutOnLeave}}
      >
        <div
          class={{dConcatClass
            "activity-dock__header"
            (if this.showsBoard "--with-back")
          }}
        >
          {{#if this.showsBoard}}
            <DButton
              @action={{this.dockBoards.showList}}
              @icon="chevron-left"
              @title={{themePrefix "boards_column.all"}}
              class="btn-transparent no-text activity-dock__back"
            />
          {{/if}}
          <h2 class="activity-dock__title">{{this.title}}</h2>
          <DButton
            @action={{this.close}}
            @icon="xmark"
            @title="close"
            class="btn-transparent no-text activity-dock__close"
          />
        </div>
        {{#if this.activityDock.bookmarksShown}}
          <BookmarksColumn />
        {{else if this.activityDock.draftsShown}}
          <DraftsColumn />
        {{else if this.activityDock.assignsShown}}
          <AssignsColumn />
        {{else if this.activityDock.boardsShown}}
          <BoardsDockColumn />
        {{else}}
          <UserMenu @closeUserMenu={{this.keepOpen}} />
        {{/if}}
      </aside>
    {{/if}}
  </template>
}
