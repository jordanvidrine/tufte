import { getOwner } from "@ember/owner";
import { settled } from "@ember/test-helpers";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import pretender, { response } from "discourse/tests/helpers/create-pretender";

module("Unit | Service | topics-column", function (hooks) {
  setupTest(hooks);

  test("a list that fails to load can be tried again", async function (assert) {
    let fail = true;
    pretender.get("/new.json", () =>
      fail
        ? response(500, {})
        : response({ topic_list: { topics: [] }, users: [] })
    );
    const topicsColumn = getOwner(this).lookup("service:topics-column");

    topicsColumn.filter({ view: "new", category: null, tag: null });
    await settled();

    assert.true(topicsColumn.failed, "the failure is kept");
    assert.false(topicsColumn.loading, "it stops loading");

    fail = false;
    topicsColumn.retry();
    await settled();

    assert.false(topicsColumn.failed, "the failure clears");
    assert.notStrictEqual(topicsColumn.list, null, "the list is shown");
  });
});
