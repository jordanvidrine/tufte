import { getOwner } from "@ember/owner";
import Service from "@ember/service";
import { click, render } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import Composer from "discourse/models/composer";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import DraftsColumn from "../../../discourse/components/drafts-column";

module("Integration | Component | DraftsColumn", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(async function () {
    const events = (this.events = []);
    this.model = {
      composeState: Composer.DRAFT,
      draftKey: "topic_1",
      anyDirty: true,
      canSaveDraft: true,
      draftSaving: false,
      draftStatus: null,
      clearState: () => events.push("clear"),
    };
    const model = this.model;
    this.owner.unregister("service:composer");
    this.owner.register(
      "service:composer",
      class extends Service {
        model = model;
        close = () => events.push("close");
        open = () => events.push("open");
        unshrink = () => events.push("unshrink");
      }
    );
    await getOwner(this).lookup("service:dock-drafts").load();
  });

  test("a minimized draft that fails to save stays", async function (assert) {
    const model = this.model;
    model.saveDraft = async () => {
      this.events.push("save");
      model.draftStatus = "Draft not saved";
    };

    await render(<template><DraftsColumn /></template>);
    await click(".post-list-item:first-child .draft-title");

    assert.deepEqual(
      this.events,
      ["save", "unshrink"],
      "it is shown with why, and the other draft isn't opened"
    );
  });

  test("a minimized draft is put away once its latest text is saved", async function (assert) {
    let savesOnTheirWay = 2;
    sinon.stub(this.model, "draftSaving").get(() => savesOnTheirWay-- > 0);
    this.model.saveDraft = async () => {
      this.events.push(savesOnTheirWay < 0 ? "save" : "save too soon");
    };

    await render(<template><DraftsColumn /></template>);
    await click(".post-list-item:first-child .draft-title");

    assert.deepEqual(
      this.events,
      ["save", "clear", "close", "open"],
      "it is saved after the save on its way, then the other opens"
    );
  });
});
