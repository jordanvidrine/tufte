import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import Service, { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";
import {
  readListFilter,
  writeListFilter,
  writeListPath,
} from "../lib/list-filter";

const LIST_ROUTE =
  /^(discovery\.(?!categories)|tag\.(?!edit|legacyRedirect)|tags\.(?!index|legacyRedirect))/;

// The query a list loads with, as its page's URL has it
function listParams({ params, subset }) {
  return { ...params, ...(subset ? { subset } : {}) };
}

/**
 * Which list the topic list beside a topic shows (topics-column.gjs). It
 * follows the last list viewed, which core keeps for going back to it, or
 * Latest before any. Filtered in the column, it keeps its own list from one
 * topic to the next, until another list is visited.
 */
export default class TopicsColumn extends Service {
  @service router;
  @service session;
  @service store;

  /** @type {import("../lib/list-filter").ListState | null} */
  @tracked chosen = null;

  @tracked failed = false;
  @tracked loading = false;

  // Only the latest request sets `loading` and `failed`
  #generation = 0;
  #lastViewed = null;
  #lastViewedURL = null;
  #latest = tracked(null);
  // Untracked: it's set as the column renders
  #loadingLatest = false;
  #own = tracked(null);
  // Off once a page other than a list or a topic, such as a user's activity
  // or messages, records its own topic list
  #viewingLists = tracked(true);

  // The list's own URL, query included, which a filter rebuilt from the
  // list can't always say (tag intersections, sorting, periods)
  #followRoute = () => {
    const route = this.router.currentRouteName ?? "";
    if (!route.startsWith("topic.")) {
      this.#viewingLists.value = LIST_ROUTE.test(route);
    }
    if (LIST_ROUTE.test(route)) {
      // Core adds a theme preview's parameter itself, and reloads the page
      // for a link that already has it
      const url = new URL(this.router.currentURL, window.location.origin);
      url.searchParams.delete("preview_theme_id");
      this.#lastViewedURL = url.pathname + url.search;
      this.#followViewed();
    }
  };

  constructor() {
    super(...arguments);
    this.router.on("routeDidChange", this.#followRoute);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off("routeDidChange", this.#followRoute);
  }

  // Through `get`: core sets it with `set`. Core clears it while the next
  // list loads, as the column closes to it, so the last one stays till then.
  get list() {
    if (this.chosen) {
      return this.#own.value;
    }
    const viewed = get(this.session, "topicList");
    if (viewed && this.#viewingLists.value) {
      this.#lastViewed = viewed;
    }
    return this.#lastViewed ?? this.#latest.value;
  }

  get state() {
    return this.chosen ?? readListFilter(this.list);
  }

  /** Where the list beside a topic is on its own. */
  get url() {
    if (!this.chosen && this.#lastViewed && this.#lastViewedURL) {
      return this.#lastViewedURL;
    }
    const path = `/${writeListPath(this.state)}`;
    const query = new URLSearchParams(listParams(this.state)).toString();
    return query ? `${path}?${query}` : path;
  }

  /** Loads Latest when no list has been viewed yet, as on a topic's link. */
  ensureList() {
    if (!this.list && !this.chosen && !this.#loadingLatest) {
      this.#loadLatest();
    }
  }

  /**
   * Filters the list in the column. Top's period and the sort stay with the
   * view they were chosen for.
   *
   * @param {Partial<import("../lib/list-filter").ListState>} changes
   */
  filter(changes) {
    const state = { ...this.state };
    delete state.unsupported;
    if (changes.view && changes.view !== state.view) {
      state.params = {};
    }
    // The list shown stays while the filtered one loads
    if (!this.chosen) {
      this.#own.value = this.list;
    }
    this.chosen = { ...state, ...changes };
    this.#loadOwn();
  }

  @bind
  retry() {
    if (this.chosen) {
      this.#loadOwn();
    } else {
      this.ensureList();
    }
  }

  // Drops the column's own list, and any request or error, for the list
  // viewed
  #followViewed() {
    this.#generation++;
    this.chosen = null;
    this.#own.value = null;
    this.loading = false;
    this.failed = false;
  }

  async #loadLatest() {
    const generation = ++this.#generation;
    const isCurrent = () => generation === this.#generation;
    this.#loadingLatest = true;
    try {
      const list = await this.store.findFiltered("topicList", {
        filter: "latest",
      });
      this.#latest.value = list;
      if (isCurrent()) {
        this.failed = false;
      }
    } catch {
      if (isCurrent()) {
        this.failed = true;
      }
    } finally {
      this.#loadingLatest = false;
    }
  }

  // The list shown stays until the next one arrives
  async #loadOwn() {
    const generation = ++this.#generation;
    const isCurrent = () => generation === this.#generation;
    const filter = writeListFilter(this.chosen);
    const params = listParams(this.chosen);

    this.loading = true;
    this.failed = false;
    try {
      const list = await this.store.findFiltered("topicList", {
        filter,
        params,
      });
      list.set("listParams", params);
      if (isCurrent()) {
        this.#own.value = list;
      }
    } catch {
      if (isCurrent()) {
        this.failed = true;
      }
    } finally {
      if (isCurrent()) {
        this.loading = false;
      }
    }
  }
}
