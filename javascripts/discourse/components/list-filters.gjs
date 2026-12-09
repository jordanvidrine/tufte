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

/**
 * @component ListFilters
 * The list bar's category and tag filters, as pills: core's category and tag
 * pickers, laid out as core's breadcrumbs lay them out, each in a pill that
 * says whether it filters the list. An unset filter is an outlined pill with
 * a plus; a set one is tinted, with a button that clears it the way the
 * picker's "all categories" and "all tags" do.
 *
 * @param {Category[]} categories - the categories the pickers offer
 * @param {Category} [category]
 * @param {boolean} [noSubcategories]
 * @param {Tag} [tag]
 */
export default class ListFilters extends Component {
  @service siteSettings;

  // As core's breadcrumbs: a picker for the top level, then one under each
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

  get showTagFilter() {
    return this.siteSettings.tagging_enabled;
  }

  get tagActive() {
    return !!this.args.tag;
  }

  // Back to the chosen category's parent (or none), keeping the tag, as the
  // picker's "all categories" does.
  @action
  clearCategory(filter) {
    DiscourseURL.routeToUrl(
      getCategoryAndTagUrl(filter.parentCategory, true, this.args.tag)
    );
  }

  @action
  clearTag() {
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
          <CategoryDrop
            class={{if
              filter.isSubcategory
              "category-breadcrumb__subcategory-selector"
              "category-breadcrumb__category-selector"
            }}
            @categories={{filter.options}}
            @category={{filter.category}}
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
          <TagDrop
            @currentCategory={{@category}}
            @noSubcategories={{@noSubcategories}}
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
