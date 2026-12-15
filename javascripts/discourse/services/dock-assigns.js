import { tracked } from "@glimmer/tracking";
import Service, { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";

/**
 * The topics assigned to the user for the activity column
 * (assigns-column.gjs), as their activity page lists them.
 */
export default class DockAssigns extends Service {
  @service currentUser;
  @service store;

  @tracked failed = false;
  @tracked list = null;

  // The assign plugin adds `can_assign` to the current user
  get enabled() {
    return !!this.currentUser?.can_assign;
  }

  @bind
  async load() {
    if (!this.enabled) {
      return;
    }
    try {
      this.list = await this.store.findFiltered("topicList", {
        filter: `topics/messages-assigned/${this.currentUser.username_lower}`,
        params: { exclude_category_ids: [-1] },
      });
      this.failed = false;
    } catch {
      this.failed = true;
    }
  }
}
