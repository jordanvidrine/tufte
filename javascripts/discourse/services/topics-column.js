import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import Service, { service } from "@ember/service";
import { readListFilter, writeListFilter } from "../lib/list-filter";

/**
 * Which list the topic list beside a topic shows (topics-column.gjs). It
 * follows the last list viewed, which core keeps for going back to it, or
 * Latest before any, until it's filtered in the column; then it keeps its
 * own.
 */
export default class TopicsColumn extends Service {
  @service session;
  @service store;

  /** @type {import("../lib/list-filter").ListState | null} */
  @tracked chosen = null;

  #lastViewed = null;
  #latest = tracked(null);
  #loadingLatest = false;
  #own = tracked(null);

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

  async #loadLatest() {
    this.#loadingLatest = true;
    try {
      this.#latest.value = await this.store.findFiltered("topicList", {
        filter: "latest",
      });
    } finally {
      this.#loadingLatest = false;
    }
  }

  async #loadOwn() {
    const filter = writeListFilter(this.chosen);
    this.#own.value = null;
    const { subset } = this.chosen;
    const list = await this.store.findFiltered("topicList", {
      filter,
      params: subset ? { subset } : {},
    });
    list.set("listParams", subset ? { subset } : {});

    // Unless filtered again meanwhile
    if (
      this.chosen &&
      writeListFilter(this.chosen) === filter &&
      this.chosen.subset === subset
    ) {
      this.#own.value = list;
    }
  }
}
