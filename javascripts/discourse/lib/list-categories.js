import { getOwner } from "@ember/owner";

/**
 * The categories core's list pickers offer: no Uncategorized where it's off,
 * and none the user has muted.
 *
 * @param {object} context - Anything with an owner.
 * @returns {import("discourse/models/category").default[]}
 */
export function listCategories(context) {
  const owner = getOwner(context);
  const site = owner.lookup("service:site");
  const siteSettings = owner.lookup("service:site-settings");
  const currentUser = owner.lookup("service:current-user");
  let categories = site.categoriesList;

  if (!siteSettings.allow_uncategorized_topics) {
    categories = categories.filter(
      (category) => category.id !== site.uncategorized_category_id
    );
  }

  const mutedIds = currentUser?.indirectly_muted_category_ids;
  if (mutedIds) {
    categories = categories.filter(
      (category) => !mutedIds.includes(category.id)
    );
  }

  return categories;
}
