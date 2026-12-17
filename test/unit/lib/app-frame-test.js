import { getOwner } from "@ember/owner";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import sinon from "sinon";
import { isAppFrame } from "../../../discourse/lib/app-frame";

module("Unit | Lib | app-frame", function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    const owner = getOwner(this);
    const site = owner.lookup("service:site");
    sinon.stub(site, "desktopView").value(true);
    site.set("narrowDesktopView", false);
    owner.lookup("service:site-settings").navigation_menu = "sidebar";
    this.router = owner.lookup("service:router");
  });

  test("frames the site's own pages, not core's full-page forms", function (assert) {
    const owner = getOwner(this);
    const route = sinon.stub(this.router, "currentRouteName");

    route.value("discovery.latest");
    assert.true(isAppFrame(owner), "a list");

    route.value("topic.fromParamsNear");
    assert.true(isAppFrame(owner), "a topic");

    for (const name of [
      "login",
      "signup",
      "activate-account",
      "account-created.index",
      "wizard.step",
      "discovery.login-required",
    ]) {
      route.value(name);
      assert.false(isAppFrame(owner), name);
    }
  });
});
