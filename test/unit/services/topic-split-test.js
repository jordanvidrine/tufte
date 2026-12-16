import { getOwner } from "@ember/owner";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";

module("Unit | Service | topic-split", function (hooks) {
  setupTest(hooks);

  test("a swap is kept for later visits", function (assert) {
    const owner = getOwner(this);
    const topicSplit = owner.lookup("service:topic-split");

    assert.false(topicSplit.swapped, "the topic starts beside the list");

    topicSplit.swap();

    assert.true(topicSplit.swapped, "the topic and list swap");
    assert.strictEqual(
      owner.lookup("service:key-value-store").get("tufte_topic_split_swapped"),
      "true",
      "the swap is saved"
    );
  });
});
