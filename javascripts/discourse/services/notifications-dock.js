import { tracked } from "@glimmer/tracking";
import EmberObject, { get } from "@ember/object";
import { getOwner } from "@ember/owner";
import { trackedArray } from "@ember/reactive/collections";
import Service, { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { bind } from "discourse/lib/decorators";
import Bookmark from "discourse/models/bookmark";
import { boardsModule } from "../lib/boards-plugin";
import { isDockAvailable } from "../lib/dock-available";

/**
 * Whether the notifications column is open beside the content
 * (notifications-dock.gjs), and whether it shows notifications, the
 * user's bookmarks, drafts or assigned topics as their activity pages list
 * them, or boards.
 * Where there is no room for it, the bell stays in the sidebar's user panel
 * and opens a menu instead.
 */
export default class NotificationsDock extends Service {
  @service currentUser;
  @service site;
  @service store;

  @tracked assignsList = null;
  @tracked boardId = null;
  @tracked boardList = null;
  @tracked boardModel = null;
  @tracked bookmarks = null;
  @tracked drafts = null;
  @tracked loadingMoreBookmarks = false;
  @tracked open = false;
  @tracked view = "notifications";

  #assignsRequested = false;
  #bookmarksMoreUrl = null;
  #bookmarksRequested = false;

  get available() {
    return !!this.currentUser && isDockAvailable(getOwner(this));
  }

  get docked() {
    return this.open && this.available;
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

  // Offered only once there is something bookmarked
  get bookmarksAvailable() {
    return this.available && this.bookmarks?.length > 0;
  }

  // Through `get`: core updates the count by `set` as drafts are saved
  get draftsAvailable() {
    return this.available && get(this.currentUser, "draft_count") > 0;
  }

  // The assign plugin adds `can_assign` to the current user
  get assignsEnabled() {
    return this.available && !!this.currentUser.can_assign;
  }

  // The boards plugin adds `can_see_any_boards` to the current user
  get boardsAvailable() {
    return (
      this.available &&
      !!this.currentUser.can_see_any_boards &&
      !!boardsModule("models/board")
    );
  }

  // Offered only once there is something assigned
  get assignsAvailable() {
    return this.assignsEnabled && this.assignsList?.topics?.length > 0;
  }

  // The badge core shows on the header avatar, in the same order of priority.
  // Through `get`: the counts update by `set`, which plain reads don't track
  get count() {
    const user = this.currentUser;
    return (
      user &&
      (get(user, "new_personal_messages_notifications_count") ||
        get(user, "unseen_reviewable_count") ||
        get(user, "all_unread_notifications_count"))
    );
  }

  /**
   * Loads the topics assigned to the user, as their activity page does.
   *
   * @param {boolean} [force] - Loads again even if it already has.
   */
  async loadAssigns(force = false) {
    if (!this.assignsEnabled || (this.#assignsRequested && !force)) {
      return;
    }
    this.#assignsRequested = true;
    this.assignsList = await this.store.findFiltered("topicList", {
      filter: `topics/messages-assigned/${this.currentUser.username_lower}`,
      params: { exclude_category_ids: [-1] },
    });
  }

  /**
   * Loads the open boards the user can see, as the boards page does.
   */
  @bind
  async loadBoards() {
    const data = await ajax("/boards/api/boards.json");
    this.boardList = data.boards.filter((board) => !board.archived);
  }

  /**
   * Shows a board in the column, loaded as its page's route loads it.
   *
   * @param {number} id
   */
  @bind
  async openBoard(id) {
    this.boardId = id;
    this.boardModel = null;
    const Board = boardsModule("models/board").default;
    const { sortCardsForColumn } = boardsModule("lib/boards-card-ordering");
    try {
      const data = await ajax(`/boards/api/boards/${id}.json`);
      const model = await Board.createPayload(data);
      model.board.columns = model.board.columns.map((column) => {
        column.cards = sortCardsForColumn(column, column.cards || []);
        return column;
      });
      if (this.boardId === id) {
        this.boardModel = model;
      }
    } catch (error) {
      if (this.boardId === id) {
        this.showAllBoards();
      }
      popupAjaxError(error);
    }
  }

  @bind
  showAllBoards() {
    this.boardId = null;
    this.boardModel = null;
    this.loadBoards();
  }

  /**
   * Loads the user's bookmarks, as their activity page does.
   *
   * @param {boolean} [force] - Loads again even if it already has.
   */
  @bind
  async loadBookmarks(force = false) {
    if (!this.available || (this.#bookmarksRequested && !force)) {
      return;
    }
    this.#bookmarksRequested = true;
    const data = await ajax(`/u/${this.currentUser.username}/bookmarks.json`);
    this.bookmarks = trackedArray(await this.#toBookmarks(data));
  }

  /**
   * Loads the user's drafts afresh, as their activity page does.
   */
  @bind
  async loadDrafts() {
    const stream = this.currentUser.userDraftsStream;
    stream.reset();
    // Given once loaded, as the drafts page's route does: core's list
    // doesn't see the first drafts added to a stream it already shows
    this.drafts = null;
    await stream.findItems(this.site);
    this.drafts = stream;
  }

  @bind
  async loadMoreBookmarks() {
    if (this.loadingMoreBookmarks || !this.#bookmarksMoreUrl) {
      return;
    }
    this.loadingMoreBookmarks = true;
    try {
      const data = await ajax({ url: this.#bookmarksMoreUrl });
      this.bookmarks.push(...(await this.#toBookmarks(data)));
    } finally {
      this.loadingMoreBookmarks = false;
    }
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
      if (view === "assigns") {
        this.loadAssigns(true);
      } else if (view === "bookmarks") {
        this.loadBookmarks(true);
      } else if (view === "drafts") {
        this.loadDrafts();
      } else if (view === "boards") {
        // Back on the board last shown, afresh
        if (this.boardId) {
          this.openBoard(this.boardId);
        } else {
          this.loadBoards();
        }
      }
    }
  }

  close() {
    this.open = false;
  }

  // As core's bookmarks route reads its response
  async #toBookmarks(data) {
    const list = data?.user_bookmark_list;
    this.#bookmarksMoreUrl = list?.more_bookmarks_url ?? null;
    if (!list?.bookmarks) {
      return [];
    }
    list.categories?.forEach((category) => this.site.updateCategory(category));
    const bookmarks = list.bookmarks.map((bookmark) => {
      const model = Bookmark.create(bookmark);
      model.topicStatus = EmberObject.create({
        closed: bookmark.closed,
        archived: bookmark.archived,
        is_warning: bookmark.is_warning,
        pinned: false,
        unpinned: false,
        invisible: bookmark.invisible,
      });
      return model;
    });
    await Bookmark.applyTransformations(bookmarks);
    return bookmarks;
  }
}
