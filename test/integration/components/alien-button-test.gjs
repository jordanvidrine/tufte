import { click, render, triggerEvent } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import AlienButton from "../../../discourse/components/alien-button";

module("Integration | Component | AlienButton", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    // As with reduced motion, for no transition of the whole page
    sinon.stub(window, "matchMedia").returns({ matches: true });
    this.store = this.owner.lookup("service:key-value-store");
    this.store.remove("tufte_alien_mode");
  });

  hooks.afterEach(function () {
    this.store.remove("tufte_alien_mode");
  });

  test("speaks while hovered", async function (assert) {
    await render(<template><AlienButton /></template>);
    assert.dom(".alien-speech").doesNotExist("is quiet at first");

    await triggerEvent(".siderail__alien", "mouseenter");
    assert.dom(".alien-speech__letter.--settled").exists("says something");
    assert
      .dom(".alien-speech__letter:not(.--settled)")
      .doesNotExist("each letter settles");

    await triggerEvent(".siderail__alien", "mouseleave");
    assert.dom(".alien-speech").doesNotExist("is quiet again");
  });

  test("turns alien mode on and off, and saves it", async function (assert) {
    await render(<template><AlienButton /></template>);
    assert.dom(".siderail__alien").hasAria("pressed", "false");

    await click(".siderail__alien");
    assert.dom(".siderail__alien").hasAria("pressed", "true");
    assert.strictEqual(this.store.get("tufte_alien_mode"), "true", "is saved");

    await click(".siderail__alien");
    assert.dom(".siderail__alien").hasAria("pressed", "false");
    assert.strictEqual(this.store.get("tufte_alien_mode"), "false", "is saved");
  });
});
