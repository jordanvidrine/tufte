import { getOwner } from "@ember/owner";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import sinon from "sinon";

module("Unit | Service | dock-manager", function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    const owner = getOwner(this);
    this.dockManager = owner.lookup("service:dock-manager");
    this.composerDock = owner.lookup("service:composer-dock");
    this.chatDock = owner.lookup("service:chat-dock");
    this.notificationsDock = owner.lookup("service:notifications-dock");
    this.topicSplit = owner.lookup("service:topic-split");

    sinon.stub(this.composerDock, "yieldCard");
    sinon.stub(this.chatDock, "putAway");
    sinon.stub(this.notificationsDock, "close");
    sinon.stub(this.topicSplit, "closeTopic");
    this.wasBeside = sinon.stub(this.topicSplit, "wasActiveBefore");
    this.wasBeside.returns(false);
  });

  test("the composer takes the column from chat and the activity panel", function (assert) {
    this.dockManager.claim("composer");

    assert.false(this.composerDock.yieldCard.called, "the composer stays");
    assert.true(this.chatDock.putAway.calledOnce, "chat is put away");
    assert.true(this.notificationsDock.close.calledOnce, "activity closes");
  });

  test("chat takes the column from the composer and the activity panel", function (assert) {
    this.chatDock.displaced = true;
    this.dockManager.claim("chat");

    assert.true(this.composerDock.yieldCard.calledOnce, "the composer yields");
    assert.false(this.chatDock.putAway.called, "chat stays");
    assert.true(this.notificationsDock.close.calledOnce, "activity closes");
    assert.false(this.chatDock.displaced, "chat is no longer displaced");
  });

  test("the activity panel takes the column from the composer and chat", function (assert) {
    this.dockManager.claim("activity");

    assert.true(this.composerDock.yieldCard.calledOnce, "the composer yields");
    assert.true(this.chatDock.putAway.calledOnce, "chat is put away");
    assert.false(this.notificationsDock.close.called, "activity stays");
  });

  test("a topic beside its list closes for chat or activity, not the composer", function (assert) {
    this.wasBeside.returns(true);

    this.dockManager.claim("composer");
    assert.false(this.topicSplit.closeTopic.called, "the composer keeps it");

    this.dockManager.claim("activity");
    assert.true(this.topicSplit.closeTopic.calledOnce, "activity closes it");
  });

  test("switching cards quickly leaves the last one", function (assert) {
    this.dockManager.claim("activity");
    this.dockManager.claim("chat");
    this.dockManager.claim("composer");

    assert.strictEqual(
      this.chatDock.putAway.callCount,
      2,
      "chat was put away for each other card"
    );
    assert.strictEqual(
      this.composerDock.yieldCard.callCount,
      2,
      "the composer yielded to each other card"
    );
  });
});
