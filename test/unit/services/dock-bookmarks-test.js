import { getOwner } from "@ember/owner";
import { settled, waitUntil } from "@ember/test-helpers";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import { logIn } from "discourse/tests/helpers/qunit-helpers";

function page(ids, more) {
  return {
    user_bookmark_list: {
      bookmarks: ids.map((id) => ({ id, bookmarkable_type: "Post" })),
      more_bookmarks_url: more,
    },
  };
}

module("Unit | Service | dock-bookmarks", function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    logIn(this.owner);
    this.dockBookmarks = getOwner(this).lookup("service:dock-bookmarks");
    this.ids = () =>
      this.dockBookmarks.bookmarks.map((bookmark) => bookmark.id);
  });

  test("a refresh drops a page still on its way", async function (assert) {
    let releasePage;
    const pageHeld = new Promise((resolve) => (releasePage = resolve));
    let first = [1, 2];
    pretender.get("/u/eviltrout/bookmarks.json", async (request) => {
      if (request.queryParams.page) {
        await pageHeld;
        return response(page([3, 4], null));
      }
      return response(page(first, "/u/eviltrout/bookmarks.json?page=1"));
    });

    await this.dockBookmarks.load();
    this.dockBookmarks.loadMore();
    first = [1, 3];
    getOwner(this).lookup("service:app-events").trigger("bookmarks:changed");
    await waitUntil(() => this.ids().includes(3));
    releasePage();
    await settled();

    assert.deepEqual(this.ids(), [1, 3], "only the refreshed list shows");
    assert.false(this.dockBookmarks.loadingMore, "it stops loading");
  });

  test("a page asked for during a refresh waits for it", async function (assert) {
    let releaseRefresh;
    const refreshHeld = new Promise((resolve) => (releaseRefresh = resolve));
    let refreshing = false;
    pretender.get("/u/eviltrout/bookmarks.json", async (request) => {
      if (request.queryParams.page === "1") {
        return response(page(refreshing ? [3, 4] : [9], null));
      }
      if (refreshing) {
        await refreshHeld;
        return response(page([1, 2], "/u/eviltrout/bookmarks.json?page=1"));
      }
      return response(page([1, 2, 3], "/u/eviltrout/bookmarks.json?page=1"));
    });

    await this.dockBookmarks.load();
    refreshing = true;
    getOwner(this).lookup("service:app-events").trigger("bookmarks:changed");
    this.dockBookmarks.loadMore();
    releaseRefresh();
    await waitUntil(() => this.ids().length === 4);
    await settled();

    assert.deepEqual(
      this.ids(),
      [1, 2, 3, 4],
      "the page after the refreshed one follows it"
    );
  });

  test("a page for the refreshed list isn't held up by the old list's", async function (assert) {
    let releaseOld;
    const oldHeld = new Promise((resolve) => (releaseOld = resolve));
    let releaseNew;
    const newHeld = new Promise((resolve) => (releaseNew = resolve));
    let refreshed = false;
    let oldAnswered = false;
    pretender.get("/u/eviltrout/bookmarks.json", async (request) => {
      if (request.queryParams.page === "1") {
        await oldHeld;
        oldAnswered = true;
        return response(page([9], null));
      }
      if (request.queryParams.page === "2") {
        await newHeld;
        return response(page([3], null));
      }
      return refreshed
        ? response(page([1, 2], "/u/eviltrout/bookmarks.json?page=2"))
        : response(page([1], "/u/eviltrout/bookmarks.json?page=1"));
    });

    await this.dockBookmarks.load();
    this.dockBookmarks.loadMore();
    refreshed = true;
    getOwner(this).lookup("service:app-events").trigger("bookmarks:changed");
    await waitUntil(() => this.ids().length === 2);
    const nextPage = this.dockBookmarks.loadMore();
    releaseOld();
    await waitUntil(() => oldAnswered);
    await new Promise((resolve) => setTimeout(resolve, 50));

    assert.true(
      this.dockBookmarks.loadingMore,
      "the old page landing doesn't end the new one's loading"
    );

    releaseNew();
    await nextPage;
    await settled();

    assert.deepEqual(this.ids(), [1, 2, 3], "the new list's page follows it");
    assert.false(this.dockBookmarks.loadingMore, "it stops loading");
  });

  test("a page that fails to load keeps the list", async function (assert) {
    pretender.get("/u/eviltrout/bookmarks.json", (request) =>
      request.queryParams.page
        ? response(500, {})
        : response(page([1, 2], "/u/eviltrout/bookmarks.json?page=1"))
    );

    await this.dockBookmarks.load();
    await this.dockBookmarks.loadMore();

    assert.deepEqual(this.ids(), [1, 2], "the list stays");
    assert.false(this.dockBookmarks.loadingMore, "it stops loading");
  });
});
