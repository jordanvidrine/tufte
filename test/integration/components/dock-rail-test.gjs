import { getOwner } from "@ember/owner";
import Service from "@ember/service";
import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import Composer from "discourse/models/composer";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import DockRail from "../../../discourse/components/dock-rail";

module("Integration | Component | DockRail", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const owner = getOwner(this);
    owner.lookup("service:capabilities").viewport = { lg: true };
    sinon.stub(this.site, "desktopView").value(true);
    this.site.set("narrowDesktopView", false);
    this.siteSettings.navigation_menu = "sidebar";
  });

  test("offers a draft to a user who can only reply", async function (assert) {
    this.currentUser.set("can_create_topic", false);
    this.owner.unregister("service:composer");
    this.owner.register(
      "service:composer",
      class extends Service {
        model = { composeState: Composer.DRAFT };
      }
    );

    await render(<template><DockRail /></template>);

    assert.dom(".dock-rail").exists("the rail is shown");
    assert
      .dom(".dock-rail__item.--new_topic")
      .exists("the resume item is shown");
    assert
      .dom(".dock-rail__item.--new_topic .siderail__dot")
      .exists("it is marked as a draft put away");
  });

  test("has no new topic item for a user who can only reply", async function (assert) {
    this.currentUser.set("can_create_topic", false);
    getOwner(this).lookup("service:dock-rail").tools = ["new_topic"];

    await render(<template><DockRail /></template>);

    assert.dom(".dock-rail").exists("the rail is shown");
    assert.dom(".dock-rail__item.--new_topic").doesNotExist("no item");
  });

  test("shows the added tools in order, and skips ones unavailable", async function (assert) {
    this.currentUser.setProperties({
      can_create_topic: true,
      can_assign: false,
    });
    getOwner(this).lookup("service:dock-rail").tools = [
      "bookmarks",
      "assigns",
      "new_topic",
    ];

    await render(<template><DockRail /></template>);

    assert.deepEqual(
      [...document.querySelectorAll(".dock-rail__item")].map(
        (item) => item.className.match(/--(\w+)/)[1]
      ),
      ["notifications", "bookmarks", "new_topic"]
    );
    assert.dom(".dock-rail__add").exists("more can be added");
  });
});
