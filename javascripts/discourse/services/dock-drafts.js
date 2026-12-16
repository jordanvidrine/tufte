import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import Service, { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";
import UserDraftsStream from "discourse/models/user-drafts-stream";

/**
 * The user's drafts for the activity column (drafts-column.gjs), as their
 * activity page lists them.
 */
export default class DockDrafts extends Service {
  @service currentUser;
  @service site;

  @tracked failed = false;
  @tracked stream = null;

  #generation = 0;

  // Through `get`: core updates the count by `set` as drafts are saved
  get any() {
    return get(this.currentUser, "draft_count") > 0;
  }

  /**
   * Loads the drafts into a stream of the column's own: core's drafts page
   * and menus share the user's. Only the latest load is shown.
   */
  @bind
  async load() {
    const generation = ++this.#generation;
    const stream = UserDraftsStream.create({ user: this.currentUser });
    // Given once loaded, as the drafts page's route does: core's list
    // doesn't see the first drafts added to a stream it already shows
    this.stream = null;
    try {
      await stream.findItems(this.site);
      if (generation === this.#generation) {
        this.stream = stream;
        this.failed = false;
      }
    } catch {
      if (generation === this.#generation) {
        this.failed = true;
      }
    }
  }
}
