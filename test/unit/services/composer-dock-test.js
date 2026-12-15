import { getOwner } from "@ember/owner";
import Service from "@ember/service";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import sinon from "sinon";
import Composer from "discourse/models/composer";

module("Unit | Service | composer-dock", function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    this.shrink = sinon.spy();
    const shrink = this.shrink;
    this.owner.unregister("service:composer");
    this.owner.register(
      "service:composer",
      class extends Service {
        model = { composeState: Composer.OPEN };
        shrink = shrink;
      }
    );
    this.composer = getOwner(this).lookup("service:composer");
    this.composerDock = getOwner(this).lookup("service:composer-dock");
    sinon.stub(this.composerDock, "docked").get(() => true);
  });

  test("yieldCard minimizes an open composer", function (assert) {
    this.composerDock.yieldCard();

    assert.true(this.shrink.calledOnce, "the composer is minimized");
  });

  test("yieldCard keeps a composer that is saving", function (assert) {
    this.composer.model = { composeState: Composer.SAVING };
    this.composerDock.yieldCard();

    assert.false(this.shrink.called, "the composer keeps its card");
  });

  test("releaseSnapshot keeps the copy while saving", function (assert) {
    this.composerDock.snapshot = document.createElement("div");
    this.composer.model = { composeState: Composer.SAVING };
    this.composerDock.releaseSnapshot();

    assert.notStrictEqual(this.composerDock.snapshot, null, "kept");

    this.composer.model = { composeState: Composer.OPEN };
    this.composerDock.releaseSnapshot();

    assert.strictEqual(this.composerDock.snapshot, null, "released after");
  });
});
