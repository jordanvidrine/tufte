import { getOwner } from "@ember/owner";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import Category from "discourse/models/category";
import {
  readListFilter,
  writeListFilter,
  writeListPath,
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

    assert.strictEqual(
      state.noSubcategories,
      undefined,
      "the category's default"
    );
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

  test("reads a list it can't filter, such as a tag intersection, as Latest", function (assert) {
    const state = readListFilter({ filter: "tags/intersection/design/css" });

    assert.true(state.unsupported, "it can't filter it");
    assert.strictEqual(state.view, "latest", "reads Latest");

    const category = getOwner(this).lookup("service:site").categories[0];
    assert.strictEqual(
      writeListFilter({ ...state, category }),
      `${this.base}/l/latest`,
      "filtering it starts from Latest"
    );
    assert.true(
      readListFilter({ filter: "topics/created-by/eviltrout" }).unsupported,
      "nor a user's topics"
    );
  });

  test("keeps top's period and the order sorted by", function (assert) {
    const top = readListFilter({
      filter: `${this.base}/l/top`,
      listParams: { filter: "top", period: "weekly" },
    });
    assert.deepEqual(top.params, { period: "weekly" }, "reads the period");
    assert.strictEqual(top.view, "top", "and the view");

    const sorted = readListFilter({
      filter: "latest",
      params: { order: "views", ascending: "true" },
    });
    assert.deepEqual(
      sorted.params,
      { order: "views", ascending: "true" },
      "reads the order"
    );
  });

  test("keeps a category with a tag", function (assert) {
    const filter = `tags/${this.base}/design/7/l/latest`;
    const state = readListFilter({ filter, topic_list: { tags: [design] } });

    assert.strictEqual(
      state.noSubcategories,
      undefined,
      "the category's default"
    );
    assert.strictEqual(writeListFilter(state), filter, "writes it back");
  });

  test("keeps a category's subcategories asked for explicitly", function (assert) {
    const category = getOwner(this).lookup("service:site").categories[0];
    const filter = `${this.base}/all/l/latest`;
    const state = readListFilter({ filter });

    assert.false(state.noSubcategories, "reads with its subcategories");

    category.default_list_filter = "none";
    assert.strictEqual(
      writeListFilter(state),
      filter,
      "writes `all` where the category leaves them out by default"
    );

    category.default_list_filter = "all";
    assert.strictEqual(
      writeListFilter(state),
      `${this.base}/l/latest`,
      "and nothing where it shows them anyway"
    );
  });

  test("names a lone tag by id to load it, and by slug in its path", function (assert) {
    const state = { view: "latest", tag: design };

    assert.strictEqual(writeListFilter(state), "tag/7/l/latest", "the filter");
    assert.strictEqual(
      writeListPath(state),
      "tag/design/7/l/latest",
      "the path"
    );
    assert.strictEqual(
      writeListPath({ view: "latest", tag: { id: 9, name: "日本" } }),
      "tag/9-tag/9/l/latest",
      "a tag without a slug, as core names it"
    );
  });
});
