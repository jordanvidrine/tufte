import { getOwner } from "@ember/owner";
import { render, rerender, settled } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import DockClaims from "../../../discourse/components/dock-claims";

module("Integration | Component | DockClaims", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const owner = getOwner(this);
    this.activityDock = owner.lookup("service:activity-dock");
    this.dockManager = owner.lookup("service:dock-manager");
    sinon.stub(this.activityDock, "available").get(() => true);
    sinon.stub(this.dockManager, "claim");
  });

  test("a card claims the column after the render that opened it", async function (assert) {
    await render(<template><DockClaims /></template>);

    this.activityDock.open = true;
    await settled();

    assert.true(
      this.dockManager.claim.calledOnceWith("activity"),
      "activity claims it"
    );
  });

  test("a card closed before its claim runs doesn't claim", async function (assert) {
    await render(<template><DockClaims /></template>);

    this.activityDock.open = true;
    await rerender();
    this.activityDock.open = false;
    await settled();

    assert.false(this.dockManager.claim.called, "no claim");
  });
});
