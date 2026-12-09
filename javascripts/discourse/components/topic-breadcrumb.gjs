import Component from "@glimmer/component";
import { array, hash } from "@ember/helper";
import { on } from "@ember/modifier";
import { action, get } from "@ember/object";
import { getOwner } from "@ember/owner";
import { cancel, scheduleOnce } from "@ember/runloop";
import { service } from "@ember/service";
import { htmlSafe } from "@ember/template";
import { modifier } from "ember-modifier";
import DButton from "discourse/components/d-button";
import TextField from "discourse/components/text-field";
import TopicAdminMenu from "discourse/components/topic-admin-menu";
import categoryLink from "discourse/helpers/category-link";
import icon from "discourse/helpers/d-icon";
import routeAction from "discourse/helpers/route-action";
import discourseDebounce from "discourse/lib/debounce";
import autoFocus from "discourse/modifiers/auto-focus";
import TopicNotificationsButton from "discourse/select-kit/components/topic-notifications-button";
import { and } from "discourse/truth-helpers";
import { i18n } from "discourse-i18n";
import { isAppFrame } from "../lib/app-frame";
import HorizontalTimelineState from "../lib/horizontal-timeline-state";
import HorizontalTimeline from "./horizontal-timeline";
import SearchButton from "./search-button";

const DEBOUNCE_DELAY = 10;

/**
 * @component TopicBreadcrumb
 * Renders a sticky breadcrumb bar at the top of topic pages
 * Shows: category / subcategory / topic title (editable), tags,
 * search and the timeline actions (admin, reply, notifications) on the right,
 * and the horizontal topic timeline along its bottom edge (desktop only).
 */
export default class TopicBreadcrumb extends Component {
  @service currentUser;
  @service header;
  @service site;
  @service router;

  trackOffset = modifier((element) => {
    this._element = element;

    // Initial calculation
    this._updateBreadcrumbHeight();

    // Watch for size changes
    this._resizeObserver = new ResizeObserver(() => {
      this._debouncedUpdateHeight();
    });
    this._resizeObserver.observe(element);

    // Cleanup on destroy
    return () => {
      this._resizeObserver?.disconnect();
      cancel(this._recalculationTimer);
      this._removeBreadcrumbHeight();
    };
  });

  _element = null;
  _resizeObserver = null;
  _recalculationTimer = null;

  /** @type {HorizontalTimelineState | null} */
  _timelineState = null;

  get topicController() {
    return getOwner(this).lookup("controller:topic");
  }

  get topic() {
    return this.header.topicInfo;
  }

  get isTopicRoute() {
    return this.router.currentRouteName?.startsWith("topic.");
  }

  get category() {
    return this.topic?.category;
  }

  get parentCategory() {
    return this.category?.parentCategory;
  }

  get grandparentCategory() {
    return this.parentCategory?.parentCategory;
  }

  get topicTitle() {
    return this.topic?.fancyTitle;
  }

  get topicUrl() {
    return this.topic?.url;
  }

  get tags() {
    if (!this.topic?.tags?.length) {
      return null;
    }
    return this.topic.tags.map((tag) =>
      typeof tag === "string" ? tag : tag.name
    );
  }

  get isPrivateMessage() {
    return this.topic?.isPrivateMessage && !this.topic?.is_warning;
  }

  get canEdit() {
    return get(this.topic, "details.can_edit");
  }

  // ---- Horizontal timeline -------------------------------------------------

  /**
   * The topic controller's model, which is what carries the post stream the
   * timeline reads. Only used while it is the same topic the header shows.
   */
  get timelineTopic() {
    const model = this.topicController?.model;
    if (!model?.postStream || model.id !== this.topic?.id) {
      return null;
    }
    return model;
  }

  get showTimeline() {
    return this.site.desktopView && !!this.timelineTopic;
  }

  /**
   * One shared state object per topic visit, so the line and the readout in
   * this bar always agree. Recreated whenever the topic changes.
   */
  get timelineState() {
    const topic = this.timelineTopic;
    if (!topic) {
      return null;
    }

    if (this._timelineState?.topic !== topic) {
      this._timelineState = new HorizontalTimelineState(
        topic,
        this.topicController.enteredIndex
      );
    }

    return this._timelineState;
  }

  get canReply() {
    return !!this.currentUser && !!get(this.topic, "details.can_create_post");
  }

  // In the app frame core's header, and its search, is hidden.
  get showSearch() {
    return isAppFrame(getOwner(this));
  }

  @action
  reply() {
    this.topicController.replyToPost(null);
  }

  // ---- Sticky offset -------------------------------------------------------

  _debouncedUpdateHeight() {
    this._recalculationTimer = discourseDebounce(
      this,
      this._updateBreadcrumbHeight,
      DEBOUNCE_DELAY
    );
  }

  _updateBreadcrumbHeight() {
    if (!this._element) {
      return;
    }

    const breadcrumbHeight = Math.floor(
      this._element.getBoundingClientRect().height
    );

    // Set the breadcrumb height so CSS can subtract it for self-positioning
    document.documentElement.style.setProperty(
      "--breadcrumb-height",
      `${breadcrumbHeight}px`
    );

    this._syncHeaderOffset(breadcrumbHeight);
  }

  _removeBreadcrumbHeight() {
    document.documentElement.style.removeProperty("--breadcrumb-height");
    this._syncHeaderOffset(0);
  }

  // The header service folds the bar's height into `headerOffset` and
  // `--header-offset`, so core's jump offsets and viewport tracking account
  // for the bar. That is tracked state, and this runs from the insert
  // modifier and the destructor, both inside a render pass, so the write is
  // deferred until the pass has finished.
  _syncHeaderOffset(breadcrumbHeight) {
    scheduleOnce(
      "afterRender",
      this.header,
      "setBreadcrumbHeight",
      breadcrumbHeight
    );
  }

  // ---- Title editing -------------------------------------------------------

  @action
  startEditing(event) {
    event?.preventDefault();

    if (!this.canEdit) {
      return;
    }

    const controller = this.topicController;
    if (controller) {
      controller.set("editingTopic", true);
    }
  }

  @action
  handleKeyDown(event) {
    const controller = this.topicController;
    if (!controller) {
      return;
    }

    if (event.key === "Escape") {
      event.preventDefault();
      controller.cancelEditingTopic();
    } else if (event.key === "Enter") {
      event.preventDefault();
      controller.finishedEditingTopic();
    }
  }

  <template>
    {{#if (and this.topic this.isTopicRoute)}}
      {{! template-lint-disable no-invalid-interactive }}
      <div
        class="topic-breadcrumb
          {{if this.topicController.editingTopic 'is-editing'}}
          {{if this.showTimeline '--with-timeline'}}"
        {{on "keydown" this.handleKeyDown}}
        {{this.trackOffset}}
      >
        <div class="topic-breadcrumb__container">
          {{#if this.topicController.editingTopic}}
            {{! Edit mode }}
            <div class="topic-breadcrumb__edit-form">
              <TextField
                @id="breadcrumb-edit-title"
                @value={{this.topicController.buffered.title}}
                class="topic-breadcrumb__input"
                {{autoFocus}}
              />
              <div class="topic-breadcrumb__edit-actions">
                <DButton
                  @action={{this.topicController.finishedEditingTopic}}
                  @icon="check"
                  @ariaLabel="composer.save_edit"
                  class="btn-primary btn-small topic-breadcrumb__save"
                />
                <DButton
                  @action={{this.topicController.cancelEditingTopic}}
                  @icon="xmark"
                  @ariaLabel="composer.cancel"
                  class="btn-default btn-small topic-breadcrumb__cancel"
                />
              </div>
            </div>
          {{else}}
            {{! Display mode }}
            <div class="topic-breadcrumb__path">
              {{#if this.isPrivateMessage}}
                <span class="topic-breadcrumb__segment --pm">
                  {{icon "envelope"}}
                  <span>Messages</span>
                </span>
                <span class="topic-breadcrumb__separator">/</span>
              {{else}}
                {{#if this.grandparentCategory}}
                  <span class="topic-breadcrumb__segment --category">
                    {{categoryLink
                      this.grandparentCategory
                      (hash hideParent=true allowUncategorized=true)
                    }}
                  </span>
                  <span class="topic-breadcrumb__separator">/</span>
                {{/if}}

                {{#if this.parentCategory}}
                  <span class="topic-breadcrumb__segment --category">
                    {{categoryLink
                      this.parentCategory
                      (hash hideParent=true allowUncategorized=true)
                    }}
                  </span>
                  <span class="topic-breadcrumb__separator">/</span>
                {{/if}}

                {{#if this.category}}
                  <span class="topic-breadcrumb__segment --category">
                    {{categoryLink
                      this.category
                      (hash hideParent=true allowUncategorized=true)
                    }}
                  </span>
                  <span class="topic-breadcrumb__separator">/</span>
                {{/if}}
              {{/if}}

              {{#if this.topicTitle}}
                <span class="topic-breadcrumb__segment --title">
                  {{#if this.canEdit}}
                    <a
                      href={{this.topicUrl}}
                      class="topic-breadcrumb__link"
                      {{on "click" this.startEditing}}
                    >
                      {{htmlSafe this.topicTitle}}
                      <span class="topic-breadcrumb__edit-icon">
                        {{icon "pencil"}}
                      </span>
                    </a>
                  {{else}}
                    <a href={{this.topicUrl}} class="topic-breadcrumb__link">
                      {{htmlSafe this.topicTitle}}
                    </a>
                  {{/if}}
                </span>
              {{/if}}

              {{! Transient position readout: only while dragging the
                  timeline or while it has keyboard focus }}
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

            {{#if this.tags}}
              <div class="topic-breadcrumb__tags">
                {{#each this.tags as |tag|}}
                  <a
                    href="/tag/{{tag}}"
                    class="topic-breadcrumb__tag"
                    data-tag-name={{tag}}
                  >{{tag}}</a>
                {{/each}}
              </div>
            {{/if}}
          {{/if}}

          {{#if this.showTimeline}}
            {{! Timeline actions, moved here from core's vertical timeline }}
            <div class="topic-breadcrumb__actions">
              {{#if this.showSearch}}
                <SearchButton
                  @triggerClass="btn-transparent topic-breadcrumb__action topic-breadcrumb__search"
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

              {{#if this.canReply}}
                <DButton
                  class="btn-transparent topic-breadcrumb__action topic-breadcrumb__reply"
                  title={{i18n "topic.reply.help"}}
                  @action={{this.reply}}
                  @icon="reply"
                />
              {{/if}}

              {{#if this.currentUser}}
                <TopicNotificationsButton
                  class="topic-breadcrumb__notifications"
                  @expanded={{false}}
                  @topic={{this.timelineTopic}}
                />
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
