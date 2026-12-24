import Service from "@ember/service";
import { click, render, triggerEvent, waitFor } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import Hearth from "../../../discourse/components/hearth";

function files(name, type) {
  const dataTransfer = new DataTransfer();
  dataTransfer.items.add(new File(["-"], name, { type }));
  return { dataTransfer };
}

module("Integration | Component | Hearth", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    this.owner.unregister("service:look");
    this.owner.register(
      "service:look",
      class extends Service {
        active = "christmas";
      }
    );
    this.store = this.owner.lookup("service:key-value-store");
    this.store.remove("tufte_hearth_muted");
  });

  hooks.afterEach(function () {
    this.store.remove("tufte_hearth_muted");
  });

  test("shows only in Christmas mode", async function (assert) {
    this.owner.lookup("service:look").active = null;
    await render(<template><Hearth /></template>);
    assert.dom(".hearth").doesNotExist();
  });

  test("mutes the fire, and saves it", async function (assert) {
    await render(<template><Hearth /></template>);
    assert.dom(".hearth__sound").doesNotHaveClass("--muted");

    await click(".hearth__sound");
    assert.dom(".hearth__sound").hasClass("--muted");
    assert.strictEqual(this.store.get("tufte_hearth_muted"), "true");

    await click(".hearth__sound");
    assert.dom(".hearth__sound").doesNotHaveClass("--muted");
    assert.strictEqual(this.store.get("tufte_hearth_muted"), "false");
  });

  test("turns the radio on and off", async function (assert) {
    await render(<template><Hearth /></template>);
    assert.dom(".hearth__radio").hasAria("pressed", "false");

    await click(".hearth__radio");
    await waitFor(".hearth__radio[aria-pressed='true']");
    assert.dom(".hearth__radio").hasAria("pressed", "true");

    await click(".hearth__radio");
    await waitFor(".hearth__radio[aria-pressed='false']");
    assert.dom(".hearth__radio").hasAria("pressed", "false");
  });

  test("offers to take a file, and plays only audio", async function (assert) {
    const errors = [];
    this.owner.unregister("service:toasts");
    this.owner.register(
      "service:toasts",
      class extends Service {
        error({ data }) {
          errors.push(data.message);
        }
      }
    );
    await render(<template><Hearth /></template>);

    const notes = files("notes.txt", "text/plain");
    await triggerEvent(".hearth__radio", "dragover", notes);
    assert.dom(".hearth__radio").hasClass("--over");

    await triggerEvent(".hearth__radio", "drop", notes);
    assert.dom(".hearth__radio").doesNotHaveClass("--over");
    assert.dom(".hearth__radio").hasAria("pressed", "false");
    assert.strictEqual(errors.length, 1, "says why");
  });
});
