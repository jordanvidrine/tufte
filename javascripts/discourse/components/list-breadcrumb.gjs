import Component from "@glimmer/component";
import { service } from "@ember/service";
import { calculateFilterMode } from "discourse/lib/filter-mode";
import { TRACKED_QUERY_PARAM_VALUE } from "discourse/lib/topic-list-tracked-filter";
import { applyValueTransformer } from "discourse/lib/transformer";
import NavItem from "discourse/models/nav-item";
import ListFilters from "./list-filters";
import ListViewsMenu from "./list-views-menu";

/**
 * @component ListBreadcrumb
 * The topic bar (topic-breadcrumb.gjs) for topic lists and the categories
 * page, with the list's filters and view in place of the topic's path.
 *
 * The list's own actions stay core's; the stylesheet lays them over the
 * right end of this bar.
 */
export default class ListBreadcrumb extends Component {
  @service currentUser;
  @service mobileTabBar;
  @service router;
  @service site;
  @service siteSettings;

  get show() {
    return !!this.#filterType && !this.#additionalTags;
  }

  // Core's mobile tab bar carries the list's views itself.
  get showViewsMenu() {
    return !this.mobileTabBar.enabled;
  }

  get category() {
    return this.#isCategoriesRoute
      ? this.#attributes?.parentCategory
      : this.#attributes?.category;
  }

  get noSubcategories() {
    return this.#attributes?.noSubcategories;
  }

  get tag() {
    return this.#attributes?.tag;
  }

  // Mirrors the categories core's own pickers offer.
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

  get filterMode() {
    return calculateFilterMode({
      category: this.category,
      filterType: this.#filterType,
      noSubcategories: this.noSubcategories,
    });
  }

  // Built as core's list navigation builds them, so plugins' items and
  // transforms apply here too.
  get navItems() {
    const items = NavItem.buildList(this.category, {
      filterType: this.#filterType,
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
      filterType: this.#filterType,
    });
  }

  // Tag intersections keep core's controls: the view picker does not apply
  // to them.
  get #additionalTags() {
    return this.#attributes?.additionalTags;
  }

  get #attributes() {
    return this.router.currentRoute?.attributes;
  }

  get #filterType() {
    return this.#isCategoriesRoute
      ? "categories"
      : this.#attributes?.filterType;
  }

  get #isCategoriesRoute() {
    return this.router.currentRouteName === "discovery.categories";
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
            {{#if this.showViewsMenu}}
              <span class="topic-breadcrumb__divider"></span>
              <ListViewsMenu
                @category={{this.category}}
                @filterMode={{this.filterMode}}
                @navItems={{this.navItems}}
                @noSubcategories={{this.noSubcategories}}
                @tag={{this.tag}}
              />
            {{/if}}
          </div>
        </div>
      </div>
    {{/if}}
  </template>
}
