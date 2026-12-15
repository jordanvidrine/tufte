import { getOwner } from "@ember/owner";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import Category from "discourse/models/category";
import {
  readListFilter,
  writeListFilter,
} from "../../../discourse/lib/list-filter";

const design = { id: 7, name: "design", slug: "design" };

module("Unit | Lib | list-filter", function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    const category = getOwner(this).lookup("service:site").categories[0];
    this.base = `c/${Category.slugFor(category)}/${category.id}`;
  });

  test("reads and writes a plain view", function (assert) {
    const state = readListFilter({ filter: "latest" });

    assert.strictEqual(state.view, "latest", "reads the view");
    assert.strictEqual(writeListFilter(state), "latest", "writes it back");
  });

  test("keeps a category without its subcategories", function (assert) {
    const filter = `${this.base}/none/l/latest`;
    const state = readListFilter({ filter });

    assert.true(state.noSubcategories, "reads no subcategories");
    assert.strictEqual(writeListFilter(state), filter, "writes it back");
  });

  test("keeps no subcategories under a tag", function (assert) {
    const filter = `tags/${this.base}/none/design/7/l/latest`;
    const state = readListFilter({ filter, topic_list: { tags: [design] } });

    assert.true(state.noSubcategories, "reads no subcategories");
    assert.strictEqual(state.tag, design, "reads the tag");
    assert.strictEqual(writeListFilter(state), filter, "writes it back");
  });

  test("tells untagged topics in a category from no subcategories", function (assert) {
    const filter = `tags/${this.base}/none/l/new`;
    const state = readListFilter({ filter });

    assert.false(state.noSubcategories, "not no subcategories");
    assert.strictEqual(state.tag, "none", "reads untagged");
    assert.strictEqual(state.view, "new", "reads the view");
    assert.strictEqual(writeListFilter(state), filter, "writes it back");
  });

  test("keeps the subset", function (assert) {
    const state = readListFilter({
      filter: "new",
      listParams: { subset: "replies" },
    });

    assert.strictEqual(state.subset, "replies", "reads the subset");
  });
});
