import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action } from "@ember/object";
import { next } from "@ember/runloop";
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
 * @component NotificationsDock
 * Core's user menu in a card after the content, opened from the dock rail's
 * bell (notifications-bell.gjs) or the user menu's shortcut, or core's
 * user's bookmarks, drafts or assigned topics, or boards, opened from the
 * rail. It stays open as items are followed. Only one card docks at a time,
 * so opening it puts away the others.
 */
export default class NotificationsDock extends Component {
  @service appEvents;
  @service chatDock;
  @service composer;
  @service composerDock;
  @service header;
  @service notificationsDock;
  @service topicSplit;

  slideOutOnLeave = modifier(
    (element) => () => slideOut(element.cloneNode(true), "--dock-column-width")
  );

  // A topic beside its list closes rather than taking the content's width.
  // Checked in `next`, untracked, so other cards leaving can't rerun this.
  claimDock = modifier(() => {
    next(() => {
      if (this.topicSplit.wasActiveBefore(this.notificationsDock)) {
        this.topicSplit.closeTopic();
      }
      if (this.composerDock.docked) {
        this.composer.shrink();
      }
      this.chatDock.putAway();
    });
  });

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this._onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this._onKeyboardTrigger);
    });
  }

  @action
  close() {
    this.notificationsDock.close();
  }

  // Core closes its menu as an item is followed; the column stays
  @action
  keepOpen() {}

  // Core has already opened the hidden header's user menu; open the column
  @bind
  _onKeyboardTrigger({ type }) {
    if (type !== "user" || !this.notificationsDock.available) {
      return;
    }
    this.header.userVisible = false;
    this.notificationsDock.toggle();
  }

  get showsBoard() {
    return (
      this.notificationsDock.boardsShown && !!this.notificationsDock.boardId
    );
  }

  get title() {
    switch (this.notificationsDock.view) {
      case "bookmarks":
        return i18n("user.bookmarks");
      case "drafts":
        return i18n("user_action_groups.15");
      case "assigns":
        return i18n(themePrefix("dock_rail.assigns"));
      case "boards":
        return (
          this.notificationsDock.boardModel?.board.unicode_name ??
          i18n(themePrefix("dock_rail.boards"))
        );
      default:
        return i18n("user.notifications");
    }
  }

  <template>
    {{#if this.notificationsDock.docked}}
      {{bodyClass "has-docked-notifications"}}
      <aside
        aria-label={{this.title}}
        class="notifications-dock"
        {{this.claimDock}}
        {{this.slideOutOnLeave}}
      >
        <div
          class={{dConcatClass
            "notifications-dock__header"
            (if this.showsBoard "--with-back")
          }}
        >
          {{#if this.showsBoard}}
            <DButton
              @action={{this.notificationsDock.showAllBoards}}
              @icon="chevron-left"
              @title={{themePrefix "boards_column.all"}}
              class="btn-transparent no-text notifications-dock__back"
            />
          {{/if}}
          <h2 class="notifications-dock__title">{{this.title}}</h2>
          <DButton
            @action={{this.close}}
            @icon="xmark"
            @title="close"
            class="btn-transparent no-text notifications-dock__close"
          />
        </div>
        {{#if this.notificationsDock.bookmarksShown}}
          <BookmarksColumn />
        {{else if this.notificationsDock.draftsShown}}
          <DraftsColumn />
        {{else if this.notificationsDock.assignsShown}}
          <AssignsColumn />
        {{else if this.notificationsDock.boardsShown}}
          <BoardsDockColumn />
        {{else}}
          <UserMenu @closeUserMenu={{this.keepOpen}} />
        {{/if}}
      </aside>
    {{/if}}
  </template>
}
