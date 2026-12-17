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

  // A refresh drops pages still on their way for the list it replaces
  #generation = 0;
  // A page asked for while the first page loads, asked for once it has
  #moreWanted = false;
  #moreUrl = null;
  // The list a page on its way is for, by generation
  #paging = null;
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
    if (!this.#pending) {
      const pending = this.#load().finally(() => {
        if (this.#pending === pending) {
          this.#pending = null;
          if (this.#moreWanted) {
            this.#moreWanted = false;
            this.loadMore();
          }
        }
      });
      this.#pending = pending;
    }
    return this.#pending;
  }

  /**
   * Loads the next page. One that fails leaves the list, to try again. While
   * the first page loads, the page after it waits: the URL it has may be the
   * list's being replaced.
   */
  @bind
  async loadMore() {
    if (this.#pending) {
      this.#moreWanted = true;
      return;
    }
    // A page for a list since replaced doesn't hold up this one's
    const generation = this.#generation;
    if (this.#paging === generation || !this.#moreUrl) {
      return;
    }
    this.#paging = generation;
    this.loadingMore = true;
    try {
      const page = await this.#toPage(await ajax({ url: this.#moreUrl }));
      if (generation === this.#generation) {
        this.bookmarks.push(...page.bookmarks);
        this.#moreUrl = page.moreUrl;
      }
    } catch {
      // The next scroll to the end asks again
    } finally {
      if (this.#paging === generation) {
        this.#paging = null;
        this.loadingMore = false;
      }
    }
  }

  // A load already on its way, the first one included, may predate the
  // change: this one replaces it
  #onChanged() {
    if (this.bookmarks || this.#pending) {
      this.#pending = null;
      this.load();
    }
  }

  async #load() {
    const generation = ++this.#generation;
    try {
      const page = await this.#toPage(
        await ajax(`/u/${this.currentUser.username}/bookmarks.json`)
      );
      if (generation === this.#generation) {
        this.bookmarks = trackedArray(page.bookmarks);
        this.#moreUrl = page.moreUrl;
        this.#paging = null;
        this.loadingMore = false;
        this.failed = false;
      }
    } catch {
      if (generation === this.#generation) {
        this.failed = true;
      }
    }
  }

  // As core's bookmarks route reads its response
  async #toPage(data) {
    const list = data?.user_bookmark_list;
    const moreUrl = list?.more_bookmarks_url ?? null;
    if (!list?.bookmarks) {
      return { bookmarks: [], moreUrl };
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
    return { bookmarks, moreUrl };
  }
}
