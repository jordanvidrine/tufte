import { destroy } from "@ember/destroyable";
import { getOwner, setOwner } from "@ember/owner";
import { settled } from "@ember/test-helpers";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import { followTrackingState } from "../../../discourse/lib/follow-tracking-state";

module("Unit | Lib | follow-tracking-state", function (hooks) {
  setupTest(hooks);

  test("a list follows posts read elsewhere", async function (assert) {
    const owner = getOwner(this);
    const tracking = owner.lookup("service:topic-tracking-state");
    tracking.loadStates([
      {
        topic_id: 1,
        highest_post_number: 10,
        last_read_post_number: 2,
        notification_level: 2,
      },
    ]);
    const topic = owner.lookup("service:store").createRecord("topic", {
      id: 1,
      posts_count: 10,
      highest_post_number: 10,
      last_read_post_number: 2,
      unread_posts: 8,
    });
    const list = {};
    setOwner(list, owner);

    followTrackingState(list, () => [topic]);
    tracking.updateSeen(1, 6);
    await settled();

    assert.strictEqual(topic.last_read_post_number, 6, "the read post moves");
    assert.strictEqual(topic.unread_posts, 4, "the unread count drops");

    destroy(list);
    await settled();
    tracking.updateSeen(1, 9);
    await settled();

    assert.strictEqual(
      topic.last_read_post_number,
      6,
      "it stops following once the list is gone"
    );
  });
});
