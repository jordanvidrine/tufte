import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import Service, { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";
import { readListFilter, writeListFilter } from "../lib/list-filter";

const LIST_ROUTE =
  /^(discovery\.(?!categories)|tag\.(?!edit|legacyRedirect)|tags\.(?!index|legacyRedirect))/;

/**
 * Which list the topic list beside a topic shows (topics-column.gjs). It
 * follows the last list viewed, which core keeps for going back to it, or
 * Latest before any, until it's filtered in the column; then it keeps its
 * own.
 */
export default class TopicsColumn extends Service {
  @service router;
  @service session;
  @service store;

  /** @type {import("../lib/list-filter").ListState | null} */
  @tracked chosen = null;

  /** Whether the list shown failed to load, for trying again. */
  @tracked failed = false;

  @tracked loading = false;

  #lastViewed = null;
  #lastViewedURL = null;
  #latest = tracked(null);
  // Untracked: it's set as the column renders
  #loadingLatest = false;
  #own = tracked(null);

  // The list's own URL, query included, which a filter rebuilt from the
  // list can't always say (tag intersections, sorting, periods)
  #followRoute = () => {
    if (LIST_ROUTE.test(this.router.currentRouteName ?? "")) {
      // Core adds a theme preview's parameter itself, and reloads the page
      // for a link that already has it
      const url = new URL(this.router.currentURL, window.location.origin);
      url.searchParams.delete("preview_theme_id");
      this.#lastViewedURL = url.pathname + url.search;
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
    if (viewed) {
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
    const { subset } = this.state;
    const path = `/${writeListFilter(this.state)}`;
    return subset ? `${path}?subset=${subset}` : path;
  }

  /** Loads Latest when no list has been viewed yet, as on a topic's link. */
  ensureList() {
    if (!this.list && !this.chosen && !this.#loadingLatest) {
      this.#loadLatest();
    }
  }

  /** Shows the list with these of its filters changed. */
  filter(changes) {
    this.chosen = { ...this.state, ...changes };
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

  async #loadLatest() {
    this.#loadingLatest = true;
    try {
      const list = await this.store.findFiltered("topicList", {
        filter: "latest",
      });
      this.failed = false;
      this.#latest.value = list;
    } catch {
      this.failed = !this.chosen;
    } finally {
      this.#loadingLatest = false;
    }
  }

  // The list shown stays until the next one arrives
  async #loadOwn() {
    const filter = writeListFilter(this.chosen);
    const { subset } = this.chosen;
    const isCurrent = () =>
      this.chosen &&
      writeListFilter(this.chosen) === filter &&
      this.chosen.subset === subset;

    this.loading = true;
    this.failed = false;
    try {
      const list = await this.store.findFiltered("topicList", {
        filter,
        params: subset ? { subset } : {},
      });
      list.set("listParams", subset ? { subset } : {});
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
