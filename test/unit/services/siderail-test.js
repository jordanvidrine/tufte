import { getOwner } from "@ember/owner";
import Service from "@ember/service";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import { logIn } from "discourse/tests/helpers/qunit-helpers";

module("Unit | Service | siderail", function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    this.currentUser = logIn(getOwner(this));
    this.currentUser.set("user_option", {
      chat_header_indicator_preference: "all_new",
    });
  });

  function stubTracking(owner, { urgent, unread }) {
    owner.unregister("service:chat-tracking-state-manager");
    owner.register(
      "service:chat-tracking-state-manager",
      class extends Service {
        allChannelUrgentCount = () => urgent;
        publicChannelUnreadCount = () => unread;
        hasUnreadThreads = () => false;
      }
    );
    return owner.lookup("service:siderail");
  }

  test("chat has no badge while notifications are paused", function (assert) {
    const siderail = stubTracking(getOwner(this), { urgent: 2, unread: 5 });
    assert.deepEqual(siderail.chatBadge, { count: "2" }, "a count");

    this.currentUser.updateDoNotDisturbStatus(moment().add(1, "hour").format());
    assert.strictEqual(siderail.chatBadge, null, "no count while paused");
  });

  test("chat has no dot while notifications are paused", function (assert) {
    const siderail = stubTracking(getOwner(this), { urgent: 0, unread: 5 });
    assert.deepEqual(siderail.chatBadge, { dot: true }, "a dot");

    this.currentUser.updateDoNotDisturbStatus(moment().add(1, "hour").format());
    assert.strictEqual(siderail.chatBadge, null, "no dot while paused");
  });
});
