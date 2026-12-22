import Service from "@ember/service";
import { render } from "@ember/test-helpers";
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
});
