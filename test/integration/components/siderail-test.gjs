import Service from "@ember/service";
import { render, settled } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import Siderail from "../../../discourse/components/siderail";

module("Integration | Component | Siderail", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    sinon.stub(this.site, "desktopView").value(true);
    this.site.set("narrowDesktopView", false);
    this.siteSettings.navigation_menu = "sidebar";
    this.owner.unregister("service:live-rooms");
    this.owner.register(
      "service:live-rooms",
      class extends Service {
        rooms = [{ slug: "watercooler" }];
      }
    );
  });

  test("links to the first available live room", async function (assert) {
    this.siteSettings.live_enabled = true;
    await render(<template><Siderail /></template>);

    assert
      .dom('.siderail a[href="/live/r/watercooler"] .d-icon-microphone-lines')
      .exists("the microphone links to the room");
  });

  test("omits live rooms when disabled", async function (assert) {
    this.siteSettings.live_enabled = false;
    await render(<template><Siderail /></template>);

    assert.dom(".siderail").exists("the rail is shown");
    assert.dom('.siderail a[href*="/live/r/"]').doesNotExist("no room link");
  });

  test("shows no messages count while notifications are paused", async function (assert) {
    const badge = '.siderail__item[title^="Messages"] .badge-notification';
    this.currentUser.set("new_personal_messages_notifications_count", 3);
    await render(<template><Siderail /></template>);
    assert.dom(badge).hasText("3", "the count is shown");

    this.currentUser.updateDoNotDisturbStatus(moment().add(1, "hour").format());
    await settled();
    assert.dom(badge).doesNotExist("no count while paused");
    assert
      .dom('.siderail__item[title="Messages"]')
      .exists("nor in the place's name");

    this.currentUser.updateDoNotDisturbStatus(null);
    await settled();
    assert.dom(badge).hasText("3", "the count is back");
  });
});
