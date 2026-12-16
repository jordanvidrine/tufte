import Category from "discourse/models/category";
import Site from "discourse/models/site";

// The filters the column can read and write again: a view, under a
// category, a tag, or both
const LIST_FILTER = /^(?:(?:tags\/)?c\/.+\/l\/|tag\/[^/]+\/l\/)?([^/]+)$/;
const KEPT_PARAMS = ["period", "order", "ascending"];

/**
 * @typedef {object} ListState
 * @property {string} view - "latest", "new"...
 * @property {Category} [category]
 * @property {boolean} [noSubcategories]
 * @property {object|"none"} [tag] - A tag, or "none" for untagged topics.
 * @property {string} [subset] - New's "topics" or "replies".
 * @property {object} [params] - Top's period, and the order sorted by.
 * @property {boolean} [unsupported] - A list the column can't filter, such
 *   as a tag intersection: read as Latest.
 */

/**
 * What a topic list shows, read from its filter as core's list routes write
 * it (`c/general/4/l/new`, `tag/7/l/latest`...).
 *
 * @param {import("discourse/models/topic-list").default} [list]
 * @returns {ListState}
 */
export function readListFilter(list) {
  const filter = list?.filter ?? "latest";
  const view = filter.match(LIST_FILTER)?.[1];
  if (!view || !Site.current().filters?.includes(view)) {
    return { view: "latest", unsupported: true };
  }

  const categoryId = filter.match(
    /^(?:tags\/)?c\/(?:[^/]+\/)*?(\d+)(?:\/|$)/
  )?.[1];
  const category = categoryId ? Category.findById(Number(categoryId)) : null;

  let tag = null;
  if (filter.startsWith("tag/") || filter.startsWith("tags/c/")) {
    tag = list?.topic_list?.tags?.[0] ?? "none";
  }

  const listParams = list?.listParams ?? list?.params ?? {};
  const params = Object.fromEntries(
    KEPT_PARAMS.filter((name) => listParams[name]).map((name) => [
      name,
      listParams[name],
    ])
  );

  return {
    view,
    subset: listParams.subset ?? null,
    params,
    category,
    noSubcategories: filter.startsWith("c/")
      ? /\/\d+\/none\//.test(filter)
      : // In a tag's path, a `none` before the tag; alone, it means untagged
        filter.startsWith("tags/c/") &&
        /\/\d+\/none\/(?!l\/)[^/]+\/\d+/.test(filter),
    tag,
  };
}

/**
 * A topic list filter, as core's list routes write it.
 *
 * @param {ListState} state
 * @returns {string}
 */
export function writeListFilter({ view, category, noSubcategories, tag }) {
  const end = `/l/${view}`;
  const categoryPart = category
    ? `c/${Category.slugFor(category)}/${category.id}${noSubcategories ? "/none" : ""}`
    : null;

  if (tag) {
    const untagged = tag === "none";
    if (categoryPart) {
      const tagPart = untagged ? "none" : `${tag.slug ?? tag.name}/${tag.id}`;
      return `tags/${categoryPart}/${tagPart}${end}`;
    }
    return `tag/${untagged ? "none" : tag.id}${end}`;
  }

  return categoryPart ? `${categoryPart}${end}` : view;
}
