import Component from "@glimmer/component";
import { array, hash } from "@ember/helper";
import { on } from "@ember/modifier";
import { action, get } from "@ember/object";
import { getOwner } from "@ember/owner";
import { cancel, scheduleOnce } from "@ember/runloop";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import { modifier } from "ember-modifier";
import TopicAdminMenu from "discourse/components/topic-admin-menu";
import TopicContentLanguagePreferences from "discourse/components/topic-content-language-preferences";
import TopicMetadata from "discourse/components/topic-metadata";
import DMenu from "discourse/float-kit/components/d-menu";
import routeAction from "discourse/helpers/route-action";
import discourseDebounce from "discourse/lib/debounce";
import renderTags from "discourse/lib/render-tags";
import { userPath } from "discourse/lib/url";
import TopicNotificationsButton from "discourse/select-kit/components/topic-notifications-button";
import { and } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DDropdownMenu from "discourse/ui-kit/d-dropdown-menu";
import DTextField from "discourse/ui-kit/d-text-field";
import dCategoryLink from "discourse/ui-kit/helpers/d-category-link";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import dAutoFocus from "discourse/ui-kit/modifiers/d-auto-focus";
import { i18n } from "discourse-i18n";
import { isAppFrame } from "../lib/app-frame";
import HorizontalTimelineState from "../lib/horizontal-timeline-state";
import tagItems, { tagMenuRow } from "../lib/tag-items";
import HorizontalTimeline from "./horizontal-timeline";
import SearchButton from "./search-button";
import TagMenu from "./tag-menu";
import TopicTags from "./topic-tags";

const DEBOUNCE_DELAY = 10;

/**
 * @component TopicBreadcrumb
 * The sticky bar at the top of topic pages: the category path and the topic's
 * title (editable in place), its tags, search and core's timeline actions,
 * and the horizontal timeline along its bottom edge on desktop.
 */
export default class TopicBreadcrumb extends Component {
  @service currentUser;
  @service header;
  @service languageNameLookup;
  @service router;
  @service site;
  @service siteSettings;
  @service chatDock;
  @service topicSplit;

  trackOffset = modifier((element) => {
    this.#element = element;
    this.#updateBreadcrumbHeight();

    this.#resizeObserver = new ResizeObserver(() => {
      this.#recalculationTimer = discourseDebounce(
        this,
        this.#updateBreadcrumbHeight,
        DEBOUNCE_DELAY
      );
    });
    this.#resizeObserver.observe(element);

    return () => {
      this.#resizeObserver?.disconnect();
      cancel(this.#recalculationTimer);
      document.documentElement.style.removeProperty("--breadcrumb-height");
      this.#syncHeaderOffset(0);
    };
  });

  #element = null;
  #recalculationTimer = null;
  #resizeObserver = null;

  /** @type {HorizontalTimelineState | null} */
  #timelineState = null;

  get messagesUrl() {
    return userPath(`${this.currentUser?.username_lower}/messages`);
  }

  get isTopicRoute() {
    return this.router.currentRouteName?.startsWith("topic.");
  }

  get topic() {
    return this.header.topicInfo;
  }

  get topicController() {
    return getOwner(this).lookup("controller:topic");
  }

  // Editors of the title, and of its translation alone (topic.js editTopic)
  get canEdit() {
    return (
      !!get(this.topic, "details.can_edit") ||
      !!get(this.topic, "can_localize_topic")
    );
  }

  get translationLanguage() {
    return this.languageNameLookup.getLanguageName(
      this.topicController?.translationLocale
    );
  }

  /** The category's parents, outermost first. */
  get ancestorCategories() {
    const ancestors = [];
    let parent = this.category?.parentCategory;
    while (parent) {
      ancestors.unshift(parent);
      parent = parent.parentCategory;
    }
    return ancestors;
  }

  get category() {
    return this.topic?.category;
  }

  get isPrivateMessage() {
    return this.topic?.isPrivateMessage && !this.topic?.is_warning;
  }

  get tagCountLabel() {
    const count = this.topic?.tags?.length;
    return count ? String(count) : null;
  }

  // Core's renderer, so plugins' tag list items (addTagsHtmlCallback) show
  get tagsHtml() {
    return this.topic ? renderTags(this.topic) : "";
  }

  get tagRows() {
    return this.topic ? tagItems(this.topic).map(tagMenuRow) : [];
  }

  get topicTitle() {
    return this.topic?.fancyTitle;
  }

  get topicUrl() {
    return this.topic?.url;
  }

  get showTimeline() {
    return this.site.desktopView && !!this.timelineTopic;
  }

  /** One per topic visit, so the line and the readout always agree. */
  get timelineState() {
    const topic = this.timelineTopic;
    if (!topic) {
      return null;
    }

    if (this.#timelineState?.topic !== topic) {
      this.#timelineState = new HorizontalTimelineState(
        topic,
        this.topicController.enteredIndex
      );
    }

    return this.#timelineState;
  }

  /**
   * The topic controller's model, which carries the post stream. Only while
   * it is the topic the header shows.
   */
  get timelineTopic() {
    const model = this.topicController?.model;
    if (!model?.postStream || model.id !== this.topic?.id) {
      return null;
    }
    return model;
  }

  get canReply() {
    return !!this.currentUser && !!get(this.topic, "details.can_create_post");
  }

  // In the app frame core's header, and its search, is hidden.
  get showSearch() {
    return isAppFrame(getOwner(this));
  }

  // On the edit form only: elsewhere in the bar Enter follows links and
  // presses buttons
  @action
  handleKeyDown(event) {
    const controller = this.topicController;
    // The choosers' own keys pick and close their menus
    if (
      !controller ||
      event.defaultPrevented ||
      event.isComposing ||
      event.target.closest(".select-kit")
    ) {
      return;
    }

    if (event.key === "Escape") {
      event.preventDefault();
      controller.cancelEditingTopic();
    } else if (
      event.key === "Enter" &&
      event.target.closest(".topic-breadcrumb__title-field")
    ) {
      event.preventDefault();
      controller.finishedEditingTopic();
    }
  }

  @action
  reply() {
    this.topicController.replyToPost(null);
  }

  get canJumpEnd() {
    const state = this.timelineState;
    return this.showTimeline && !!state && state.current < state.total;
  }

  @action
  startEditing(event) {
    event?.preventDefault();

    if (!this.canEdit) {
      return;
    }

    // Core's, which asks whether to edit the original or the translation
    this.topicController?.editTopic();
  }

  // The header service folds the height into the header offset. That is
  // state this render read, so the write waits for the render to finish.
  #syncHeaderOffset(breadcrumbHeight) {
    scheduleOnce(
      "afterRender",
      this.header,
      "setBreadcrumbHeight",
      breadcrumbHeight
    );
  }

  #updateBreadcrumbHeight() {
    if (!this.#element) {
      return;
    }

    const breadcrumbHeight = Math.floor(
      this.#element.getBoundingClientRect().height
    );
    document.documentElement.style.setProperty(
      "--breadcrumb-height",
      `${breadcrumbHeight}px`
    );
    this.#syncHeaderOffset(breadcrumbHeight);
  }

  @action
  toggleSplit() {
    this.topicSplit.toggle();
  }

  @action
  swapSplit() {
    this.topicSplit.swap();
  }

  @action
  closeSplit() {
    this.topicSplit.closeTopic();
  }

  <template>
    {{#if (and this.topic this.isTopicRoute)}}
      <div
        class={{dConcatClass
          "topic-breadcrumb"
          (if this.topicController.editingTopic "is-editing")
          (if this.showTimeline "--with-timeline")
        }}
        {{this.trackOffset}}
      >
        <div class="topic-breadcrumb__container">
          {{#if this.topicController.editingTopic}}
            {{! template-lint-disable no-invalid-interactive }}
            <div
              class="topic-breadcrumb__edit-form"
              {{on "keydown" this.handleKeyDown}}
            >
              <div class="topic-breadcrumb__title-field">
                {{! As core's title editor, which the page renders too: its id is taken }}
                {{#if this.topicController.editingTopicLocalization}}
                  <div class="editing-localization-indicator">
                    {{dIcon "language"}}
                    {{i18n
                      "topic.localizations.editing_translation"
                      language=this.translationLanguage
                    }}
                  </div>
                  <DTextField
                    @id="breadcrumb-edit-title"
                    @maxlength={{this.siteSettings.max_topic_title_length}}
                    @value={{this.topicController.translationTitle}}
                    {{dAutoFocus}}
                  />
                {{else}}
                  <DTextField
                    @id="breadcrumb-edit-title"
                    @maxlength={{this.siteSettings.max_topic_title_length}}
                    @value={{this.topicController.buffered.title}}
                    {{dAutoFocus}}
                  />
                {{/if}}
              </div>
              {{! Core's category and tag choosers, with their outlets }}
              <div class="topic-breadcrumb__edit-meta">
                <TopicMetadata
                  @buffered={{this.topicController.buffered}}
                  @canEditTags={{this.topicController.canEditTags}}
                  @minimumRequiredTags={{this.topicController.minimumRequiredTags}}
                  @model={{this.topicController.model}}
                  @onCancel={{this.topicController.cancelEditingTopic}}
                  @onSave={{this.topicController.finishedEditingTopic}}
                  @showCategoryChooser={{this.topicController.showCategoryChooser}}
                  @topicCategoryChanged={{this.topicController.topicCategoryChanged}}
                  @topicTagsChanged={{this.topicController.topicTagsChanged}}
                />
              </div>
            </div>
          {{else}}
            <div class="topic-breadcrumb__path">
              {{#if this.isPrivateMessage}}
                <a
                  class="topic-breadcrumb__segment --pm"
                  href={{this.messagesUrl}}
                >
                  {{dIcon "envelope"}}
                  <span>{{i18n
                      (themePrefix "topic_breadcrumb.messages")
                    }}</span>
                </a>
                <span class="topic-breadcrumb__separator">/</span>
              {{else}}
                {{#if this.ancestorCategories.length}}
                  {{! Stands in for the parents where the bar is narrow }}
                  <DMenu
                    @icon="ellipsis"
                    @identifier="topic-breadcrumb-ancestors"
                    @modalForMobile={{true}}
                    @title={{i18n (themePrefix "topic_breadcrumb.parents")}}
                    @triggerClass="btn-transparent topic-breadcrumb__ancestors"
                  >
                    <:content>
                      <DDropdownMenu as |dropdown|>
                        {{#each this.ancestorCategories as |ancestor|}}
                          <dropdown.item>
                            {{dCategoryLink
                              ancestor
                              (hash hideParent=true allowUncategorized=true)
                            }}
                          </dropdown.item>
                        {{/each}}
                      </DDropdownMenu>
                    </:content>
                  </DMenu>
                  <span
                    class="topic-breadcrumb__separator --ancestors-separator"
                  >/</span>

                  {{#each this.ancestorCategories as |ancestor|}}
                    <span
                      class="topic-breadcrumb__segment --category --ancestor"
                    >
                      {{dCategoryLink
                        ancestor
                        (hash hideParent=true allowUncategorized=true)
                      }}
                    </span>
                    <span
                      class="topic-breadcrumb__separator --ancestor"
                    >/</span>
                  {{/each}}
                {{/if}}

                {{#if this.category}}
                  <span class="topic-breadcrumb__segment --category">
                    {{dCategoryLink
                      this.category
                      (hash hideParent=true allowUncategorized=true)
                    }}
                  </span>
                  <span class="topic-breadcrumb__separator">/</span>
                {{/if}}
              {{/if}}

              {{#if this.topicTitle}}
                {{! The page's heading: the stylesheet hides core's title }}
                <h1 class="topic-breadcrumb__segment --title">
                  {{#if this.canEdit}}
                    <a
                      href={{this.topicUrl}}
                      class="topic-breadcrumb__link"
                      {{on "click" this.startEditing}}
                    >
                      <span
                        class="topic-breadcrumb__title fancy-title"
                      >{{trustHTML this.topicTitle}}</span>
                      <span class="topic-breadcrumb__edit-icon">
                        {{dIcon "pencil"}}
                      </span>
                    </a>
                  {{else}}
                    <a href={{this.topicUrl}} class="topic-breadcrumb__link">
                      <span
                        class="topic-breadcrumb__title fancy-title"
                      >{{trustHTML this.topicTitle}}</span>
                    </a>
                  {{/if}}
                </h1>
              {{/if}}

              {{#if this.timelineState.showReadout}}
                <div class="topic-breadcrumb__readout" aria-hidden="true">
                  <span class="topic-breadcrumb__readout-position">
                    {{i18n
                      "topic.timeline.replies_short"
                      current=this.timelineState.current
                      total=this.timelineState.total
                    }}
                  </span>
                  {{#if this.timelineState.formattedDate}}
                    <span class="topic-breadcrumb__readout-date">
                      {{this.timelineState.formattedDate}}
                    </span>
                  {{/if}}
                </div>
              {{/if}}
            </div>

            {{#if this.tagsHtml}}
              <div class="topic-breadcrumb__tags">
                <TopicTags
                  @inTopic={{true}}
                  @outletArgs={{hash topic=this.topic}}
                />
              </div>

              {{! Stands in for the tags where the bar is narrow }}
              <DMenu
                @icon="tag"
                @identifier="topic-breadcrumb-tags"
                @label={{this.tagCountLabel}}
                @modalForMobile={{true}}
                @title={{i18n (themePrefix "topic_breadcrumb.tags")}}
                @triggerClass="btn-transparent topic-breadcrumb__tags-toggle"
              >
                <:content>
                  <TagMenu @tags={{this.tagRows}} />
                </:content>
              </DMenu>
            {{/if}}
          {{/if}}

          {{#if this.showTimeline}}
            <div class="topic-breadcrumb__actions">
              {{#if this.showSearch}}
                <SearchButton
                  class="btn-transparent topic-breadcrumb__action topic-breadcrumb__search"
                />
              {{/if}}

              {{#if this.currentUser}}
                <TopicAdminMenu
                  @buttonClasses="btn-transparent topic-breadcrumb__action"
                  @convertToPrivateMessage={{this.topicController.convertToPrivateMessage}}
                  @convertToPublicTopic={{this.topicController.convertToPublicTopic}}
                  @deleteTopic={{this.topicController.deleteTopic}}
                  @recoverTopic={{this.topicController.recoverTopic}}
                  @resetBumpDate={{this.topicController.resetBumpDate}}
                  @showChangeTimestamp={{routeAction "showChangeTimestamp"}}
                  @showFeatureTopic={{routeAction "showFeatureTopic"}}
                  @showTopicSlowModeUpdate={{routeAction
                    "showTopicSlowModeUpdate"
                  }}
                  @showTopicTimerModal={{routeAction "showTopicTimerModal"}}
                  @toggleArchived={{this.topicController.toggleArchived}}
                  @toggleClosed={{this.topicController.toggleClosed}}
                  @toggleMultiSelect={{this.topicController.toggleMultiSelect}}
                  @toggleVisibility={{this.topicController.toggleVisibility}}
                  @topic={{this.timelineTopic}}
                />
              {{/if}}

              {{#if this.timelineTopic.has_localized_content}}
                <TopicContentLanguagePreferences
                  class="btn-transparent topic-breadcrumb__action"
                />
              {{/if}}

              {{#if this.canJumpEnd}}
                <DButton
                  class="btn-transparent topic-breadcrumb__action topic-breadcrumb__jump-end"
                  @action={{this.topicController.jumpEnd}}
                  @icon="arrow-down"
                  @title={{themePrefix "topic_breadcrumb.jump_end"}}
                />
              {{/if}}

              {{#if this.canReply}}
                <DButton
                  class="btn-transparent topic-breadcrumb__action topic-breadcrumb__reply"
                  @action={{this.reply}}
                  @icon="reply"
                  @title="topic.reply.help"
                />
              {{/if}}

              {{#if this.currentUser}}
                <TopicNotificationsButton
                  class="topic-breadcrumb__notifications"
                  @expanded={{false}}
                  @topic={{this.timelineTopic}}
                />
              {{/if}}

              {{#if this.topicSplit.available}}
                {{#if this.topicSplit.active}}
                  {{#unless this.chatDock.inContent}}
                    <DButton
                      class="btn-transparent topic-breadcrumb__action topic-breadcrumb__swap-split"
                      @action={{this.swapSplit}}
                      @icon="tufte-swap"
                      @title={{themePrefix "topic_breadcrumb.swap_split"}}
                    />
                  {{/unless}}
                  <DButton
                    class="btn-transparent topic-breadcrumb__action topic-breadcrumb__split --full"
                    @action={{this.toggleSplit}}
                    @icon="tufte-maximize"
                    @title={{themePrefix "topic_breadcrumb.full_width"}}
                  />
                  <DButton
                    class="btn-transparent topic-breadcrumb__action topic-breadcrumb__close-split"
                    @action={{this.closeSplit}}
                    @icon="xmark"
                    @title={{if
                      this.chatDock.inContent
                      (themePrefix "topic_breadcrumb.close_beside_chat")
                      (themePrefix "topic_breadcrumb.close_split")
                    }}
                  />
                {{else}}
                  <DButton
                    class="btn-transparent topic-breadcrumb__action topic-breadcrumb__split --side"
                    @action={{this.toggleSplit}}
                    @icon="tufte-panel-right"
                    @title={{themePrefix "topic_breadcrumb.beside_list"}}
                  />
                {{/if}}
              {{/if}}
            </div>
          {{/if}}
        </div>

        {{#if this.showTimeline}}
          {{! Keyed on the topic so the line fully re-renders per topic }}
          {{#each (array this.timelineTopic) key="id"}}
            <HorizontalTimeline
              @state={{this.timelineState}}
              @jumpToIndex={{this.topicController.jumpToIndex}}
              @jumpEnd={{this.topicController.jumpEnd}}
            />
          {{/each}}
        {{/if}}
      </div>
    {{/if}}
  </template>
}
