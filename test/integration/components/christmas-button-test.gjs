import { click, render } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import ChristmasButton from "../../../discourse/components/christmas-button";

module("Integration | Component | ChristmasButton", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    // As with reduced motion, for no transition of the whole page
    sinon.stub(window, "matchMedia").returns({ matches: true });
    this.store = this.owner.lookup("service:key-value-store");
    this.store.remove("tufte_look");
  });

  hooks.afterEach(function () {
    this.store.remove("tufte_look");
  });

  test("turns Christmas on and off, and saves it", async function (assert) {
    await render(<template><ChristmasButton /></template>);
    assert.dom(".siderail__christmas").hasAria("pressed", "false");

    await click(".siderail__christmas");
    assert.dom(".siderail__christmas").hasAria("pressed", "true");
    assert.strictEqual(this.store.get("tufte_look"), "christmas", "is saved");

    await click(".siderail__christmas");
    assert.dom(".siderail__christmas").hasAria("pressed", "false");
    assert.notStrictEqual(
      this.store.get("tufte_look"),
      "christmas",
      "is saved"
    );
  });
});
