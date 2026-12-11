import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import { isDockAvailable } from "../lib/dock-available";

/**
 * Whether the notifications column is open beside the content
 * (notifications-dock.gjs). Where there is no room for it, the bell stays in
 * the sidebar's user panel and opens a menu instead.
 */
export default class NotificationsDock extends Service {
  @service currentUser;

  @tracked open = false;

  get available() {
    return !!this.currentUser && isDockAvailable(getOwner(this));
  }

  get docked() {
    return this.open && this.available;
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

  toggle() {
    this.open = !this.open;
  }

  close() {
    this.open = false;
  }
}
