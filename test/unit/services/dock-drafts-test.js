import { getOwner } from "@ember/owner";
import { settled, waitUntil } from "@ember/test-helpers";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import { logIn } from "discourse/tests/helpers/qunit-helpers";

module("Unit | Service | dock-drafts", function (hooks) {
  setupTest(hooks);

  test("the latest load shows, and core's own stream is left alone", async function (assert) {
    const currentUser = logIn(this.owner);
    const shared = currentUser.userDraftsStream;
    shared.content.push("kept");

    let releaseFirst;
    const firstHeld = new Promise((resolve) => (releaseFirst = resolve));
    let calls = 0;
    pretender.get("/drafts.json", async () => {
      if (++calls === 1) {
        await firstHeld;
        return response(500, {});
      }
      return response({ drafts: [] });
    });
    const dockDrafts = getOwner(this).lookup("service:dock-drafts");

    dockDrafts.load();
    dockDrafts.load();
    await waitUntil(() => dockDrafts.stream);
    releaseFirst();
    await settled();

    assert.notStrictEqual(dockDrafts.stream, null, "the latest list shows");
    assert.false(dockDrafts.failed, "the earlier failure is dropped");
    assert.notStrictEqual(dockDrafts.stream, shared, "with its own stream");
    assert.deepEqual(shared.content, ["kept"], "core's stream is untouched");
  });
});
