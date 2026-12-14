import Component from "@glimmer/component";
import { cached } from "@glimmer/tracking";
import { fn, hash } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import PluginOutlet from "discourse/components/plugin-outlet";
import categoryVariables from "discourse/helpers/category-variables";
import lazyHash from "discourse/helpers/lazy-hash";
import DiscourseURL, { getCategoryAndTagUrl } from "discourse/lib/url";
import CategoryDrop from "discourse/select-kit/components/category-drop";
import TagDrop from "discourse/select-kit/components/tag-drop";
import DButton from "discourse/ui-kit/d-button";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import { CategoryPickDrop, TagPickDrop } from "./list-filter-drops";

/**
 * @component ListFilters
 * The list bar's category and tag filters: core's pickers, laid out as core's
 * breadcrumbs lay them out, each in a pill. A set filter is tinted and has a
 * button that clears it the way the picker's "all categories" and "all tags" do.
 *
 * @param {Category[]} categories - the categories the pickers offer
 * @param {Category} [category]
 * @param {boolean} [noSubcategories]
 * @param {Tag} [tag]
 * @param {(category: Category, noSubcategories: boolean) => void} [onPickCategory]
 *   Given, the filters hand over what's chosen instead of going to its list.
 * @param {(tag: Tag | "none" | null) => void} [onPickTag]
 */
export default class ListFilters extends Component {
  @service siteSettings;

  // As core's breadcrumbs: one picker for the top level, then one under each
  // chosen category that has subcategories.
  @cached
  get categoryFilters() {
    const ancestors = this.args.category?.ancestors || [];
    const parents = [undefined, ...ancestors];
    const chosen = [...ancestors, undefined];

    return parents
      .map((parentCategory, index) => {
        const category = chosen[index];
        const noSubcategories = !category && this.args.noSubcategories;

        return {
          category,
          parentCategory,
          noSubcategories,
          isSubcategory: !!parentCategory,
          active: !!category || noSubcategories,
          options: this.args.categories.filter(
            (c) => c.get("parentCategory.id") === parentCategory?.id
          ),
          hasOptions: !parentCategory || parentCategory.has_children,
        };
      })
      .filter((filter) => filter.hasOptions);
  }

  get categoryDrop() {
    return this.args.onPickCategory ? CategoryPickDrop : CategoryDrop;
  }

  get tagDrop() {
    return this.args.onPickTag ? TagPickDrop : TagDrop;
  }

  get showTagFilter() {
    return this.siteSettings.tagging_enabled;
  }

  get tagActive() {
    return !!this.args.tag;
  }

  // Back to the parent category, keeping the tag, as "all categories" does.
  @action
  clearCategory(filter) {
    if (this.args.onPickCategory) {
      this.args.onPickCategory(filter.parentCategory, false);
      return;
    }
    DiscourseURL.routeToUrl(
      getCategoryAndTagUrl(filter.parentCategory, true, this.args.tag)
    );
  }

  @action
  clearTag() {
    if (this.args.onPickTag) {
      this.args.onPickTag(null);
      return;
    }
    DiscourseURL.routeToUrl(
      getCategoryAndTagUrl(this.args.category, !this.args.noSubcategories)
    );
  }

  <template>
    <ol class="list-filters">
      <PluginOutlet
        @connectorTagName="li"
        @name="bread-crumbs-left"
        @outletArgs={{lazyHash
          tag=@tag
          noSubcategories=@noSubcategories
          showTagsSection=this.showTagFilter
          currentCategory=@category
          categoryBreadcrumbs=this.categoryFilters
        }}
      />

      {{#each this.categoryFilters key="parentCategory.id" as |filter|}}
        <li
          class={{dConcatClass
            "list-filters__filter"
            (if filter.active "--active" "--empty")
          }}
          style={{if filter.category (categoryVariables filter.category)}}
        >
          {{#unless filter.active}}
            {{dIcon "plus" class="list-filters__add-icon"}}
          {{/unless}}
          <this.categoryDrop
            class={{if
              filter.isSubcategory
              "category-breadcrumb__subcategory-selector"
              "category-breadcrumb__category-selector"
            }}
            @categories={{filter.options}}
            @category={{filter.category}}
            @onPick={{@onPickCategory}}
            @options={{hash
              parentCategory=filter.parentCategory
              subCategory=filter.isSubcategory
              noSubcategories=filter.noSubcategories
            }}
            @tag={{@tag}}
          />
          {{#if filter.active}}
            <DButton
              class="btn-transparent list-filters__clear"
              @action={{fn this.clearCategory filter}}
              @icon="xmark"
              @translatedTitle={{i18n (themePrefix "list_filters.clear")}}
            />
          {{/if}}
        </li>
      {{/each}}

      {{#if this.showTagFilter}}
        <li
          class={{dConcatClass
            "list-filters__filter"
            (if this.tagActive "--active" "--empty")
          }}
        >
          {{#unless this.tagActive}}
            {{dIcon "plus" class="list-filters__add-icon"}}
          {{/unless}}
          <this.tagDrop
            @currentCategory={{@category}}
            @noSubcategories={{@noSubcategories}}
            @onPick={{@onPickTag}}
            @tag={{@tag}}
          />
          {{#if this.tagActive}}
            <DButton
              class="btn-transparent list-filters__clear"
              @action={{this.clearTag}}
              @icon="xmark"
              @translatedTitle={{i18n (themePrefix "list_filters.clear")}}
            />
          {{/if}}
        </li>
      {{/if}}

      <PluginOutlet
        @connectorTagName="li"
        @name="bread-crumbs-right"
        @outletArgs={{lazyHash
          tag=@tag
          noSubcategories=@noSubcategories
          showTagsSection=this.showTagFilter
          currentCategory=@category
          categoryBreadcrumbs=this.categoryFilters
        }}
      />
    </ol>
  </template>
}
