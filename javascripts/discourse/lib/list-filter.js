import Category from "discourse/models/category";

/**
 * @typedef {object} ListState
 * @property {string} view - "latest", "new"...
 * @property {Category} [category]
 * @property {boolean} [noSubcategories]
 * @property {object|"none"} [tag] - A tag, or "none" for untagged topics.
 * @property {string} [subset] - New's "topics" or "replies".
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
  const view = filter.includes("/l/")
    ? filter.split("/l/").at(-1).split("/")[0]
    : filter.split("/")[0];

  const categoryId = filter.match(
    /^(?:tags\/)?c\/(?:[^/]+\/)*?(\d+)(?:\/|$)/
  )?.[1];
  const category = categoryId ? Category.findById(Number(categoryId)) : null;

  let tag = null;
  if (filter.startsWith("tag/") || filter.startsWith("tags/c/")) {
    tag = list?.topic_list?.tags?.[0] ?? "none";
  }

  return {
    view,
    subset: list?.listParams?.subset ?? list?.params?.subset ?? null,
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
