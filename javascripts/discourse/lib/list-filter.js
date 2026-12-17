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
 * @property {boolean} [noSubcategories] - True for the category's topics
 *   alone, false for its subcategories' too, unset for the category's
 *   default.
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
    noSubcategories: readScope(filter),
    tag,
  };
}

// Whether a category's list leaves out its subcategories: `none` or `all`
// after the category, or neither for the category's default
function readScope(filter) {
  const inCategory = filter.startsWith("c/");
  if (!inCategory && !filter.startsWith("tags/c/")) {
    return undefined;
  }
  if (/\/\d+\/all\//.test(filter)) {
    return false;
  }
  const none = inCategory
    ? /\/\d+\/none\//.test(filter)
    : // In a tag's path, a `none` before the tag; alone, it means untagged
      /\/\d+\/none\/(?!l\/)[^/]+\/\d+/.test(filter);
  return none || undefined;
}

// As core's category links (getCategoryAndTagUrl): `all` only where the
// category leaves its subcategories out by default
function scopePart(category, noSubcategories) {
  if (noSubcategories) {
    return "/none";
  }
  return noSubcategories === false && category.default_list_filter === "none"
    ? "/all"
    : "";
}

/**
 * A topic list filter, as core's list routes write it, for loading the list.
 *
 * @param {ListState} state
 * @returns {string}
 */
export function writeListFilter(state) {
  return writeList(state, { tagSlug: false });
}

/**
 * Where a list is in the browser. Unlike its filter, a lone tag's path has
 * the tag's slug before its id.
 *
 * @param {ListState} state
 * @returns {string}
 */
export function writeListPath(state) {
  return writeList(state, { tagSlug: true });
}

// As core's tag links name a tag in a path
function tagPath(tag) {
  return `${encodeURIComponent(tag.slug || `${tag.id}-tag`)}/${tag.id}`;
}

function writeList({ view, category, noSubcategories, tag }, { tagSlug }) {
  const end = `/l/${view}`;
  const categoryPart = category
    ? `c/${Category.slugFor(category)}/${category.id}${scopePart(category, noSubcategories)}`
    : null;

  if (tag) {
    const untagged = tag === "none";
    if (categoryPart) {
      return `tags/${categoryPart}/${untagged ? "none" : tagPath(tag)}${end}`;
    }
    if (untagged) {
      return `tag/none${end}`;
    }
    return `tag/${tagSlug ? tagPath(tag) : tag.id}${end}`;
  }

  return categoryPart ? `${categoryPart}${end}` : view;
}
