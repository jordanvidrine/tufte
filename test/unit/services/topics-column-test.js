import { getOwner } from "@ember/owner";
import { settled, waitUntil } from "@ember/test-helpers";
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

  test("Latest arriving late keeps a filtered list's failure", async function (assert) {
    let releaseLatest;
    const latestHeld = new Promise((resolve) => (releaseLatest = resolve));
    pretender.get("/latest.json", async () => {
      await latestHeld;
      return response({ topic_list: { topics: [] }, users: [] });
    });
    pretender.get("/new.json", () => response(500, {}));
    const topicsColumn = getOwner(this).lookup("service:topics-column");

    topicsColumn.ensureList();
    topicsColumn.filter({ view: "new", category: null, tag: null });
    await waitUntil(() => topicsColumn.failed);
    releaseLatest();
    await settled();

    assert.true(topicsColumn.failed, "the failure is kept");
    assert.false(topicsColumn.loading, "it stops loading");
  });

  test("the last filter chosen wins, whichever answers first", async function (assert) {
    let releaseNew;
    const newHeld = new Promise((resolve) => (releaseNew = resolve));
    pretender.get("/new.json", async () => {
      await newHeld;
      return response({ topic_list: { topics: [] }, users: [] });
    });
    pretender.get("/unread.json", () =>
      response({ topic_list: { topics: [] }, users: [] })
    );
    const topicsColumn = getOwner(this).lookup("service:topics-column");

    topicsColumn.filter({ view: "new", category: null, tag: null });
    topicsColumn.filter({ view: "unread", category: null, tag: null });
    await waitUntil(() => !topicsColumn.loading);
    releaseNew();
    await settled();

    assert.strictEqual(topicsColumn.list.filter, "unread", "Unread shows");
    assert.false(topicsColumn.loading, "it stops loading");
  });
});
