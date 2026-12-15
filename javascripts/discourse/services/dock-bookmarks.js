import { tracked } from "@glimmer/tracking";
import EmberObject from "@ember/object";
import { trackedArray } from "@ember/reactive/collections";
import Service, { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { bind } from "discourse/lib/decorators";
import Bookmark from "discourse/models/bookmark";

/**
 * The user's bookmarks for the activity column (bookmarks-column.gjs), as
 * their activity page lists them. Kept fresh as bookmarks are made or
 * removed anywhere once loaded.
 */
export default class DockBookmarks extends Service {
  @service appEvents;
  @service currentUser;
  @service site;

  /** @type {Bookmark[] | null} */
  @tracked bookmarks = null;

  @tracked failed = false;
  @tracked loadingMore = false;

  #moreUrl = null;
  #pending = null;

  constructor() {
    super(...arguments);
    this.appEvents.on("bookmarks:changed", this, this.#onChanged);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.appEvents.off("bookmarks:changed", this, this.#onChanged);
  }

  /** Loads the first page, sharing a load already on its way. */
  @bind
  load() {
    this.#pending ??= this.#load().finally(() => (this.#pending = null));
    return this.#pending;
  }

  @bind
  async loadMore() {
    if (this.loadingMore || !this.#moreUrl) {
      return;
    }
    this.loadingMore = true;
    try {
      const data = await ajax({ url: this.#moreUrl });
      this.bookmarks.push(...(await this.#toBookmarks(data)));
    } finally {
      this.loadingMore = false;
    }
  }

  #onChanged() {
    if (this.bookmarks) {
      this.load();
    }
  }

  async #load() {
    try {
      const data = await ajax(`/u/${this.currentUser.username}/bookmarks.json`);
      this.bookmarks = trackedArray(await this.#toBookmarks(data));
      this.failed = false;
    } catch {
      this.failed = true;
    }
  }

  // As core's bookmarks route reads its response
  async #toBookmarks(data) {
    const list = data?.user_bookmark_list;
    this.#moreUrl = list?.more_bookmarks_url ?? null;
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
