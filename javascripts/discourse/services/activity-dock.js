import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";
import { isDockAvailable } from "../lib/dock-available";

/**
 * Whether the activity column is open beside the content
 * (activity-dock.gjs), and which view it shows: notifications, or the
 * user's bookmarks, drafts, assigned topics or boards, each loaded by its
 * own service. Where there is no room for it, the bell stays in the
 * sidebar's user panel and opens a menu instead.
 */
export default class ActivityDock extends Service {
  @service currentUser;
  @service dockAssigns;
  @service dockBoards;
  @service dockBookmarks;
  @service dockDrafts;
  @service dockManager;

  @tracked open = false;

  /** @type {"notifications"|"bookmarks"|"drafts"|"assigns"|"boards"} */
  @tracked view = "notifications";

  get available() {
    return !!this.currentUser && isDockAvailable(getOwner(this));
  }

  /** Whether it wants the column, shown or waiting for it. */
  get requested() {
    return this.open && this.available;
  }

  /** Whether it shows: the dock manager decides between the cards. */
  get docked() {
    return this.dockManager.active === "activity";
  }

  get notificationsShown() {
    return this.docked && this.view === "notifications";
  }

  get bookmarksShown() {
    return this.docked && this.view === "bookmarks";
  }

  get draftsShown() {
    return this.docked && this.view === "drafts";
  }

  get assignsShown() {
    return this.docked && this.view === "assigns";
  }

  get boardsShown() {
    return this.docked && this.view === "boards";
  }

  get bookmarksAvailable() {
    return this.available;
  }

  get draftsAvailable() {
    return this.available;
  }

  get assignsAvailable() {
    return this.available && this.dockAssigns.enabled;
  }

  get boardsAvailable() {
    return this.available && this.dockBoards.available;
  }

  // The badge core shows on the header avatar, in the same order of priority,
  // and as there, none while notifications are paused.
  // Through `get`: the counts update by `set`, which plain reads don't track
  get count() {
    const user = this.currentUser;
    if (!user || user.isInDoNotDisturb()) {
      return 0;
    }
    return (
      get(user, "new_personal_messages_notifications_count") ||
      get(user, "unseen_reviewable_count") ||
      get(user, "all_unread_notifications_count")
    );
  }

  toggle() {
    this.show("notifications");
  }

  /**
   * Opens the column on a view, swapping it if the column is open on another,
   * or closes it if it is already showing that view.
   *
   * @param {"notifications"|"bookmarks"|"drafts"|"assigns"|"boards"} view
   */
  show(view) {
    if (this.docked && this.view === view) {
      this.open = false;
    } else {
      this.view = view;
      this.open = true;
      this.reload();
    }
  }

  close() {
    this.open = false;
  }

  @bind
  reload() {
    this.#provider?.load();
  }

  get #provider() {
    return {
      assigns: this.dockAssigns,
      bookmarks: this.dockBookmarks,
      drafts: this.dockDrafts,
      boards: this.dockBoards,
    }[this.view];
  }
}
