import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import Service, { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";

/**
 * The user's drafts for the activity column (drafts-column.gjs), as their
 * activity page lists them.
 */
export default class DockDrafts extends Service {
  @service currentUser;
  @service site;

  @tracked failed = false;
  @tracked stream = null;

  // Through `get`: core updates the count by `set` as drafts are saved
  get any() {
    return get(this.currentUser, "draft_count") > 0;
  }

  /** Loads the drafts afresh. */
  @bind
  async load() {
    const stream = this.currentUser.userDraftsStream;
    stream.reset();
    // Given once loaded, as the drafts page's route does: core's list
    // doesn't see the first drafts added to a stream it already shows
    this.stream = null;
    try {
      await stream.findItems(this.site);
      this.stream = stream;
      this.failed = false;
    } catch {
      this.failed = true;
    }
  }
}
