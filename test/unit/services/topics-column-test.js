import { getOwner } from "@ember/owner";
import { settled, waitUntil } from "@ember/test-helpers";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import sinon from "sinon";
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

  test("visiting another list drops the column's own filter", async function (assert) {
    pretender.get("/new.json", () =>
      response({ topic_list: { topics: [] }, users: [] })
    );
    const owner = getOwner(this);
    const router = owner.lookup("service:router");
    const session = owner.lookup("service:session");
    const topicsColumn = owner.lookup("service:topics-column");

    topicsColumn.filter({ view: "new", category: null, tag: null });
    await settled();

    sinon.stub(router, "currentRouteName").get(() => "discovery.latest");
    sinon.stub(router, "currentURL").get(() => "/latest?order=views");
    session.set("topicList", { filter: "latest" });
    router.trigger("routeDidChange", {
      from: { name: "topic.fromParams" },
      to: { name: "discovery.latest" },
      // Core's DOM cleanup skips it: a unit test has no app to clean
      isAborted: true,
    });

    assert.strictEqual(topicsColumn.chosen, null, "the filter is dropped");
    assert.strictEqual(
      topicsColumn.list.filter,
      "latest",
      "it follows the list"
    );
    assert.strictEqual(topicsColumn.url, "/latest?order=views", "with its URL");
  });

  test("visiting a list clears Latest's failure", async function (assert) {
    pretender.get("/latest.json", () => response(500, {}));
    const owner = getOwner(this);
    const router = owner.lookup("service:router");
    const session = owner.lookup("service:session");
    const topicsColumn = owner.lookup("service:topics-column");

    topicsColumn.ensureList();
    await settled();
    assert.true(topicsColumn.failed, "Latest's failure shows");

    sinon.stub(router, "currentRouteName").get(() => "discovery.top");
    sinon.stub(router, "currentURL").get(() => "/top");
    session.set("topicList", { filter: "top" });
    // isAborted: core's DOM cleanup skips it, with no app to clean
    router.trigger("routeDidChange", {
      to: { name: "discovery.top" },
      isAborted: true,
    });

    assert.false(topicsColumn.failed, "the failure clears");
    assert.strictEqual(topicsColumn.list.filter, "top", "the list shows");
  });

  test("a list filtered by a tag closes to the tag's own page", async function (assert) {
    let loaded;
    pretender.get("/tag/7/l/latest.json", () => {
      loaded = true;
      return response({ topic_list: { topics: [] }, users: [] });
    });
    const topicsColumn = getOwner(this).lookup("service:topics-column");

    topicsColumn.filter({ tag: { id: 7, name: "design", slug: "design" } });
    await settled();

    assert.true(loaded, "it loads by the tag's id");
    assert.strictEqual(
      topicsColumn.url,
      "/tag/design/7/l/latest",
      "and links with the tag's slug"
    );
  });

  test("a filtered list keeps top's period, and loads and links with it", async function (assert) {
    let period;
    pretender.get("/top.json", (request) => {
      period = request.queryParams.period;
      return response({ topic_list: { topics: [] }, users: [] });
    });
    const topicsColumn = getOwner(this).lookup("service:topics-column");

    topicsColumn.filter({ view: "top", params: { period: "weekly" } });
    await settled();

    assert.strictEqual(period, "weekly", "it loads with the period");
    assert.strictEqual(
      topicsColumn.url,
      "/top?period=weekly",
      "and links with it"
    );
  });

  test("a user's activity list isn't followed beside topics", function (assert) {
    const owner = getOwner(this);
    const router = owner.lookup("service:router");
    const session = owner.lookup("service:session");
    const topicsColumn = owner.lookup("service:topics-column");
    let route = "discovery.latest";
    sinon.stub(router, "currentRouteName").get(() => route);
    sinon.stub(router, "currentURL").get(() => "/latest");
    const visit = (name, list) => {
      route = name;
      session.set("topicList", list);
      // isAborted: core's DOM cleanup skips it, with no app to clean
      router.trigger("routeDidChange", { to: { name }, isAborted: true });
    };

    visit("discovery.latest", { filter: "latest" });
    assert.strictEqual(topicsColumn.list.filter, "latest", "follows Latest");

    visit("userActivity.topics", { filter: "topics/created-by/eviltrout" });
    visit("topic.fromParams", session.topicList);

    assert.strictEqual(topicsColumn.list.filter, "latest", "keeps Latest");
    assert.strictEqual(topicsColumn.url, "/latest", "and its link");
  });
});
