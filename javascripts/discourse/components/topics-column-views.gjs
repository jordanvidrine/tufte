import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DMenu from "discourse/float-kit/components/d-menu";
import NavItem from "discourse/models/nav-item";
import { and, eq, not } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DDropdownMenu from "discourse/ui-kit/d-dropdown-menu";
import { i18n } from "discourse-i18n";

/**
 * @component TopicsColumnViews
 * The topic list column's view (Latest, New, Hot...) as a menu, styled as
 * the list bar's (list-views-menu.gjs) but choosing for the column only.
 * Inline, as floating menus open under the column.
 *
 * @param {import("../lib/list-filter").ListState} state
 * @param {(view: string, subset?: string) => void} onPick
 */
export default class TopicsColumnViews extends Component {
  @service currentUser;
  @service siteSettings;
  @service topicTrackingState;

  #dMenu = null;

  get views() {
    const { category, noSubcategories, tag, view } = this.args.state;
    return NavItem.buildList(category, {
      filterType: view,
      noSubcategories,
      tag: tag === "none" ? null : tag,
      siteSettings: this.siteSettings,
      skipCategoriesNavItem: true,
    }).filter((item) => item.name !== "categories");
  }

  get selected() {
    return (
      this.views.find((item) => item.name === this.args.state.view) ??
      this.views[0]
    );
  }

  // As the list bar's: core only splits New when it folds Unread into it
  get showSubsets() {
    return !!this.currentUser?.unified_new_enabled;
  }

  get subsets() {
    const { state } = this.args;
    const onNew = state.view === "new";
    const counts = {
      categoryId: state.category?.id,
      noSubcategories: state.noSubcategories,
      tagId: state.tag?.id,
    };
    this.topicTrackingState.get("messageCount");
    const newTopics = this.topicTrackingState.countNew(counts);
    const newReplies = this.topicTrackingState.countUnread(counts);

    return [
      {
        key: null,
        label: i18n("filters.new.all"),
        active: onNew && !state.subset,
      },
      {
        key: "topics",
        label:
          newTopics > 0
            ? i18n("filters.new.topics_with_count", { count: newTopics })
            : i18n("filters.new.topics"),
        active: onNew && state.subset === "topics",
      },
      {
        key: "replies",
        label:
          newReplies > 0
            ? i18n("filters.new.replies_with_count", { count: newReplies })
            : i18n("filters.new.replies"),
        active: onNew && state.subset === "replies",
      },
    ];
  }

  get subsetLabel() {
    return this.args.state.subset
      ? this.subsets.find((subset) => subset.active)?.label
      : null;
  }

  @action
  onRegisterApi(api) {
    this.#dMenu = api;
  }

  @action
  pick(view, subset = null) {
    this.#dMenu?.close();
    this.args.onPick(view, subset);
  }

  <template>
    <DMenu
      @autofocus={{true}}
      @identifier="list-views-menu"
      @inline={{true}}
      @onRegisterApi={{this.onRegisterApi}}
      @placement="bottom-start"
      @triggerClass="list-views-menu__trigger"
    >
      <:trigger>
        <span
          class="list-views-menu__label"
        >{{this.selected.displayName}}</span>
        {{#if this.subsetLabel}}
          <span
            class="list-views-menu__subset-label"
          >{{this.subsetLabel}}</span>
        {{/if}}
      </:trigger>
      <:content>
        <DDropdownMenu as |dropdown|>
          {{#each this.views as |item|}}
            {{#let
              (and (eq item.name "new") this.showSubsets)
              (eq item.name this.selected.name)
              as |hasSubsets active|
            }}
              <dropdown.item>
                <DButton
                  class={{if (and active (not hasSubsets)) "-selected"}}
                  @action={{fn this.pick item.name null}}
                  @ariaPressed={{active}}
                  @translatedLabel={{item.displayName}}
                />
              </dropdown.item>
              {{#if hasSubsets}}
                {{#each this.subsets as |subset|}}
                  <dropdown.item class="list-views-menu__subset --nested">
                    <DButton
                      class={{if subset.active "-selected"}}
                      @action={{fn this.pick "new" subset.key}}
                      @ariaPressed={{subset.active}}
                      @translatedLabel={{subset.label}}
                    />
                  </dropdown.item>
                {{/each}}
              {{/if}}
            {{/let}}
          {{/each}}
        </DDropdownMenu>
      </:content>
    </DMenu>
  </template>
}
