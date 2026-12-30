import Component from "@glimmer/component";
import { array, concat } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import NavigationItem from "discourse/components/navigation-item";
import PluginOutlet from "discourse/components/plugin-outlet";
import DMenu from "discourse/float-kit/components/d-menu";
import lazyHash from "discourse/helpers/lazy-hash";
import { filterTypeForMode } from "discourse/lib/filter-mode";
import { and, eq, not } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DDropdownMenu from "discourse/ui-kit/d-dropdown-menu";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

const NEW = "new";

const SubsetLinks = <template>
  {{#each @subsets as |subset|}}
    <@item
      class={{dConcatClass "list-views-menu__subset" (if @nested "--nested")}}
    >
      <DButton
        aria-current={{if subset.active "page"}}
        class={{if subset.active "-selected"}}
        @href={{subset.href}}
        @translatedLabel={{subset.label}}
      />
    </@item>
  {{/each}}
</template>;

// Core's nav item as a row of a menu. Where its subsets are listed under it,
// they carry the highlight.
class ViewLink extends NavigationItem {
  <template>
    {{#unless this.isHidden}}
      <@item title={{@content.title}} ...attributes>
        <DButton
          aria-current={{if this.active "page"}}
          class={{if (and this.active (not @hasSubsets)) "-selected"}}
          @href={{this.hrefLink}}
          @translatedLabel={{@content.displayName}}
        />
      </@item>
    {{/unless}}
  </template>
}

/**
 * @component ListViewsMenu
 * The list bar's last segment: the list's view (Latest, New, Hot...) as a
 * menu. Under New it lists New's subsets, which core otherwise shows as a row
 * of toggles above the list.
 *
 * @param {NavItem[]} navItems - core's nav items for the list
 * @param {string} filterMode
 * @param {Category} [category]
 * @param {Tag} [tag]
 * @param {boolean} [noSubcategories]
 * @param {boolean} [subsetsOnly] - Only New's subsets, where the views are
 *   somewhere else
 */
export default class ListViewsMenu extends Component {
  @service currentUser;
  @service router;
  @service topicTrackingState;

  #dMenu = null;

  get selectedNavItem() {
    const { navItems } = this.args;
    const filterType = filterTypeForMode(this.args.filterMode);

    return (
      navItems.find((item) => item.active === true) ||
      navItems.find((item) => item.filterType === filterType) ||
      navItems[0]
    );
  }

  get triggerClass() {
    return dConcatClass(
      "list-views-menu__trigger",
      this.args.subsetsOnly ? "--subsets" : null
    );
  }

  get currentSubsetLabel() {
    return this.subsets.find((subset) => subset.key === this.#currentSubset)
      ?.label;
  }

  // Core only splits New into topics and replies when it folds unread into
  // New.
  get showSubsets() {
    return !!this.currentUser?.unified_new_enabled;
  }

  get subsets() {
    const newItem = this.args.navItems.find((item) => item.name === NEW);
    if (!newItem) {
      return [];
    }

    const href = (subset) => {
      if (!subset) {
        return newItem.href;
      }
      const separator = newItem.href.includes("?") ? "&" : "?";
      return `${newItem.href}${separator}subset=${subset}`;
    };

    return [
      {
        key: "all",
        label: i18n("filters.new.all"),
        href: href(null),
        active: this.#onNew && !this.#currentSubset,
      },
      {
        key: "topics",
        label:
          this.#newTopicsCount > 0
            ? i18n("filters.new.topics_with_count", {
                count: this.#newTopicsCount,
              })
            : i18n("filters.new.topics"),
        href: href("topics"),
        active: this.#currentSubset === "topics",
      },
      {
        key: "replies",
        label:
          this.#newRepliesCount > 0
            ? i18n("filters.new.replies_with_count", {
                count: this.#newRepliesCount,
              })
            : i18n("filters.new.replies"),
        href: href("replies"),
        active: this.#currentSubset === "replies",
      },
    ];
  }

  get #countOptions() {
    return {
      categoryId: this.args.category?.id,
      noSubcategories: this.args.noSubcategories,
      tagId: this.args.tag?.id,
    };
  }

  get #currentSubset() {
    return this.#onNew ? this.router.currentRoute?.queryParams?.subset : null;
  }

  // Reading `messageCount` makes the counts autotrack tracking-state updates.
  get #newRepliesCount() {
    this.topicTrackingState.get("messageCount");
    return this.topicTrackingState.countUnread(this.#countOptions);
  }

  get #newTopicsCount() {
    this.topicTrackingState.get("messageCount");
    return this.topicTrackingState.countNew(this.#countOptions);
  }

  get #onNew() {
    return this.selectedNavItem?.name === NEW;
  }

  @action
  close() {
    this.#dMenu?.close();
  }

  @action
  onRegisterApi(api) {
    this.#dMenu = api;
  }

  <template>
    <DMenu
      @autofocus={{true}}
      @fallbackPlacements={{array "bottom-end" "top-start" "top-end"}}
      @identifier="list-views-menu"
      @onRegisterApi={{this.onRegisterApi}}
      @placement="bottom-start"
      @triggerClass={{this.triggerClass}}
    >
      <:trigger>
        {{#if @subsetsOnly}}
          <span class="list-views-menu__label">
            {{if
              this.currentSubsetLabel
              this.currentSubsetLabel
              (i18n (themePrefix "list_views_menu.all_new"))
            }}
          </span>
          {{dIcon "angle-down"}}
        {{else}}
          <span class="list-views-menu__label">
            {{this.selectedNavItem.displayName}}
          </span>
          {{#if this.currentSubsetLabel}}
            <span class="list-views-menu__subset-label">
              {{this.currentSubsetLabel}}
            </span>
          {{/if}}
        {{/if}}
      </:trigger>

      <:content>
        {{! Links navigate on their own; any click inside closes the menu }}
        <DDropdownMenu {{on "click" this.close}} as |dropdown|>
          {{#if @subsetsOnly}}
            <SubsetLinks @item={{dropdown.item}} @subsets={{this.subsets}} />
          {{else}}
            {{#each @navItems as |navItem|}}
              {{#let
                (and (eq navItem.name "new") this.showSubsets)
                as |hasSubsets|
              }}
                <ViewLink
                  class={{concat "nav-item_" navItem.name}}
                  @content={{navItem}}
                  @filterMode={{@filterMode}}
                  @hasSubsets={{hasSubsets}}
                  @item={{dropdown.item}}
                />
                {{#if hasSubsets}}
                  <SubsetLinks
                    @item={{dropdown.item}}
                    @nested={{true}}
                    @subsets={{this.subsets}}
                  />
                {{/if}}
              {{/let}}
            {{/each}}

            <PluginOutlet
              @connectorTagName="li"
              @name="extra-nav-item"
              @outletArgs={{lazyHash
                category=@category
                tag=@tag
                filterMode=@filterMode
              }}
            />
          {{/if}}
        </DDropdownMenu>
      </:content>
    </DMenu>
  </template>
}
