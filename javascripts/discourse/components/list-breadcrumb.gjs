import Component from "@glimmer/component";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { calculateFilterMode } from "discourse/lib/filter-mode";
import { TRACKED_QUERY_PARAM_VALUE } from "discourse/lib/topic-list-tracked-filter";
import { applyValueTransformer } from "discourse/lib/transformer";
import NavItem from "discourse/models/nav-item";
import { isAppFrame } from "../lib/app-frame";
import ListFilters from "./list-filters";
import ListViewsMenu from "./list-views-menu";

/**
 * @component ListBreadcrumb
 * The topic bar (topic-breadcrumb.gjs) for topic lists and the categories
 * page: the same bar, with the list's filters and view in place of the
 * topic's path: category and tag filters as pills (list-filters.gjs), then
 * the list's view (Latest, New, Hot...) as a menu (list-views-menu.gjs).
 *
 * The list's actions (new topic, dismiss, category settings and
 * notifications, and whatever plugins add there) stay core's own: the
 * stylesheet lays its controls over the right end of this bar.
 *
 * Only inside the app frame; elsewhere core's list controls are shown.
 */
export default class ListBreadcrumb extends Component {
  @service currentUser;
  @service discovery;
  @service router;
  @service site;
  @service siteSettings;

  get show() {
    return (
      isAppFrame(getOwner(this)) && !!this.filterType && !this.additionalTags
    );
  }

  get isCategoriesRoute() {
    return this.router.currentRouteName === "discovery.categories";
  }

  get attributes() {
    return this.router.currentRoute?.attributes;
  }

  get category() {
    return this.isCategoriesRoute
      ? this.attributes?.parentCategory
      : this.attributes?.category;
  }

  get tag() {
    return this.attributes?.tag;
  }

  // Tag intersections keep core's controls: the view picker does not apply
  // to them.
  get additionalTags() {
    return this.attributes?.additionalTags;
  }

  get noSubcategories() {
    return this.attributes?.noSubcategories;
  }

  get filterType() {
    return this.isCategoriesRoute ? "categories" : this.attributes?.filterType;
  }

  get filterMode() {
    return calculateFilterMode({
      category: this.category,
      filterType: this.filterType,
      noSubcategories: this.noSubcategories,
    });
  }

  // As core's list navigation builds them, so plugins' items and transforms
  // apply here too.
  get navItems() {
    const items = NavItem.buildList(this.category, {
      filterType: this.filterType,
      noSubcategories: this.noSubcategories,
      currentRouteQueryParams: this.router.currentRoute?.queryParams,
      tag: this.tag,
      siteSettings: this.siteSettings,
      skipCategoriesNavItem:
        this.router.currentRoute?.queryParams?.f === TRACKED_QUERY_PARAM_VALUE,
    });

    return applyValueTransformer("navigation-items", items, {
      category: this.category,
      tag: this.tag,
      filterType: this.filterType,
    });
  }

  // The categories core's own pickers offer.
  get categories() {
    let categories = this.site.categoriesList;

    if (!this.siteSettings.allow_uncategorized_topics) {
      categories = categories.filter(
        (category) => category.id !== this.site.uncategorized_category_id
      );
    }

    const mutedIds = this.currentUser?.indirectly_muted_category_ids;
    if (mutedIds) {
      categories = categories.filter(
        (category) => !mutedIds.includes(category.id)
      );
    }

    return categories;
  }

  <template>
    {{#if this.show}}
      <div class="topic-breadcrumb --list">
        <div class="topic-breadcrumb__container">
          <div class="topic-breadcrumb__path">
            <ListFilters
              @categories={{this.categories}}
              @category={{this.category}}
              @noSubcategories={{this.noSubcategories}}
              @tag={{this.tag}}
            />
            <span class="topic-breadcrumb__divider"></span>
            <ListViewsMenu
              @category={{this.category}}
              @filterMode={{this.filterMode}}
              @navItems={{this.navItems}}
              @noSubcategories={{this.noSubcategories}}
              @tag={{this.tag}}
            />
          </div>
        </div>
      </div>
    {{/if}}
  </template>
}
