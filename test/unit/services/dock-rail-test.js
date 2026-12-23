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

    const offered = ["bookmarks", "chat", "drafts"];
    dockRail.pick(["drafts"], offered);
    dockRail.pick(["bookmarks", "drafts"], offered);
    dockRail.pick(["bookmarks", "chat", "drafts"], offered);
    dockRail.pick(["chat", "drafts"], offered);

    assert.deepEqual(dockRail.tools, ["drafts", "chat"], "one was taken off");
    assert.deepEqual(this.store.getObject(KEY), ["drafts", "chat"], "saved");
  });

  test("keeps tools that weren't there to pick from", function (assert) {
    const dockRail = getOwner(this).lookup("service:dock-rail");
    dockRail.tools = ["boards", "drafts"];

    dockRail.pick(["chat"], ["chat", "drafts"]);

    assert.deepEqual(dockRail.tools, ["boards", "chat"]);
  });

  test("starts without tools when what was saved can't be read", function (assert) {
    this.store.set({ key: KEY, value: '{"chat":true}' });

    assert.deepEqual(getOwner(this).lookup("service:dock-rail").tools, []);
  });
});
