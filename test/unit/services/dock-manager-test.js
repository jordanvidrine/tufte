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
    this.activityDock = owner.lookup("service:activity-dock");
    this.topicSplit = owner.lookup("service:topic-split");

    sinon.stub(this.composerDock, "yieldCard");
    sinon.stub(this.chatDock, "putAway");
    sinon.stub(this.activityDock, "close");
    sinon.stub(this.topicSplit, "closeTopic");
    this.wasBeside = sinon.stub(this.topicSplit, "wasActiveBefore");
    this.wasBeside.returns(false);
  });

  test("the composer takes the column from chat and the activity panel", function (assert) {
    this.dockManager.claim("composer");

    assert.false(this.composerDock.yieldCard.called, "the composer stays");
    assert.true(this.chatDock.putAway.calledOnce, "chat is put away");
    assert.true(this.activityDock.close.calledOnce, "activity closes");
  });

  test("chat takes the column from the composer and the activity panel", function (assert) {
    this.chatDock.displaced = true;
    this.dockManager.claim("chat");

    assert.true(this.composerDock.yieldCard.calledOnce, "the composer yields");
    assert.false(this.chatDock.putAway.called, "chat stays");
    assert.true(this.activityDock.close.calledOnce, "activity closes");
    assert.false(this.chatDock.displaced, "chat is no longer displaced");
  });

  test("the activity panel takes the column from the composer and chat", function (assert) {
    this.dockManager.claim("activity");

    assert.true(this.composerDock.yieldCard.calledOnce, "the composer yields");
    assert.true(this.chatDock.putAway.calledOnce, "chat is put away");
    assert.false(this.activityDock.close.called, "activity stays");
  });

  test("a topic beside its list closes for chat or activity, not the composer", function (assert) {
    this.wasBeside.returns(true);

    this.dockManager.claim("composer");
    assert.false(this.topicSplit.closeTopic.called, "the composer keeps it");

    this.dockManager.claim("activity");
    assert.true(this.topicSplit.closeTopic.calledOnce, "activity closes it");
  });

  test("a card asked for while the composer saves waits, and only one shows", function (assert) {
    sinon.stub(this.composerDock, "docked").get(() => true);
    sinon.stub(this.activityDock, "requested").get(() => true);

    assert.strictEqual(
      this.dockManager.active,
      "composer",
      "the composer shows"
    );
    assert.false(this.activityDock.docked, "activity doesn't show");
    assert.deepEqual(this.dockManager.pending, ["activity"], "activity waits");
  });

  test("cancelPending closes the waiting cards, not the one shown", function (assert) {
    sinon.stub(this.composerDock, "docked").get(() => true);
    sinon.stub(this.activityDock, "requested").get(() => true);
    sinon.stub(this.chatDock, "close");

    this.dockManager.cancelPending();

    assert.true(this.activityDock.close.calledOnce, "activity closes");
    assert.false(this.chatDock.close.called, "chat, not asked for, stays");
    assert.false(this.composerDock.yieldCard.called, "the composer stays");
  });

  test("the waiting card shows once the composer closes", function (assert) {
    let composerDocked = true;
    sinon.stub(this.composerDock, "docked").get(() => composerDocked);
    sinon.stub(this.activityDock, "requested").get(() => true);

    composerDocked = false;

    assert.strictEqual(this.dockManager.active, "activity", "activity shows");
    assert.true(this.activityDock.docked, "the activity panel docks");
    assert.deepEqual(this.dockManager.pending, [], "nothing waits");
  });
});
