import { registerDestructor } from "@ember/destroyable";
import { getOwner } from "@ember/owner";
import { next } from "@ember/runloop";

/**
 * Keeps a topic list's read and unread counts current as topics are read
 * elsewhere, as core's lists do on their own pages (discovery-topics-list):
 * a list beside a topic would otherwise catch up only once left.
 *
 * @param {object} component - Owns the subscription; it ends with it.
 * @param {() => object[] | undefined} topics - The list's topics, now.
 */
export function followTrackingState(component, topics) {
  const tracking = getOwner(component).lookup("service:topic-tracking-state");
  const update = () => tracking.updateTopics(topics());
  const id = tracking.onStateChange(update);
  registerDestructor(component, () => tracking.offStateChange(id));

  // After the render: what was read while the list was away
  next(update);
}
