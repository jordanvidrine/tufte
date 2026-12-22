import { getOwner } from "@ember/owner";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";

const KEY = "tufte_dock_rail_tools";

module("Unit | Service | dock-rail", function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    this.store = getOwner(this).lookup("service:key-value-store");
    this.store.remove(KEY);
  });

  hooks.afterEach(function () {
    this.store.remove(KEY);
  });

  test("keeps the tools in the order they were added", function (assert) {
    const dockRail = getOwner(this).lookup("service:dock-rail");
    assert.deepEqual(dockRail.tools, [], "starts without any");

    dockRail.toggle("drafts");
    dockRail.toggle("bookmarks");
    dockRail.toggle("chat");
    dockRail.toggle("bookmarks");

    assert.deepEqual(dockRail.tools, ["drafts", "chat"], "one was taken off");
    assert.deepEqual(this.store.getObject(KEY), ["drafts", "chat"], "saved");
  });

  test("starts without tools when what was saved can't be read", function (assert) {
    this.store.set({ key: KEY, value: '{"chat":true}' });

    assert.deepEqual(getOwner(this).lookup("service:dock-rail").tools, []);
  });
});
