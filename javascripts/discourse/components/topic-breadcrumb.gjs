import Component from "@glimmer/component";
import { hash } from "@ember/helper";
import { on } from "@ember/modifier";
import { action, get } from "@ember/object";
import { getOwner } from "@ember/owner";
import { cancel } from "@ember/runloop";
import { service } from "@ember/service";
import { htmlSafe } from "@ember/template";
import { modifier } from "ember-modifier";
import DButton from "discourse/components/d-button";
import TextField from "discourse/components/text-field";
import categoryLink from "discourse/helpers/category-link";
import icon from "discourse/helpers/d-icon";
import discourseDebounce from "discourse/lib/debounce";
import autoFocus from "discourse/modifiers/auto-focus";
import { and } from "discourse/truth-helpers";

const DEBOUNCE_DELAY = 10;

/**
 * @component TopicBreadcrumb
 * Renders a sticky breadcrumb bar at the top of topic pages
 * Shows: category / subcategory / topic title (editable)
 * And tags below
 */
export default class TopicBreadcrumb extends Component {
  @service header;
  @service site;
  @service router;

  trackOffset = modifier((element) => {
    this._element = element;
    // Store the base header offset before we modify it
    this._baseHeaderOffset = this.header.headerOffset;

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
  _baseHeaderOffset = null;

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
    if (this.topic?.tags?.length) {
      return this.topic.tags;
    }
    return null;
  }

  get isPrivateMessage() {
    return this.topic?.isPrivateMessage && !this.topic?.is_warning;
  }

  get canEdit() {
    return get(this.topic, "details.can_edit");
  }

  _debouncedUpdateHeight() {
    this._recalculationTimer = discourseDebounce(
      this,
      this._updateBreadcrumbHeight,
      DEBOUNCE_DELAY
    );
  }

  _updateBreadcrumbHeight() {
    if (!this._element || this._baseHeaderOffset === null) {
      return;
    }

    const breadcrumbHeight = Math.floor(
      this._element.getBoundingClientRect().height
    );
    const docStyle = document.documentElement.style;

    // Set the breadcrumb height so CSS can subtract it for self-positioning
    docStyle.setProperty("--breadcrumb-height", `${breadcrumbHeight}px`);

    // Update --header-offset to include breadcrumb height for other elements
    docStyle.setProperty(
      "--header-offset",
      `${this._baseHeaderOffset + breadcrumbHeight}px`
    );
  }

  _removeBreadcrumbHeight() {
    const docStyle = document.documentElement.style;
    docStyle.removeProperty("--breadcrumb-height");
    // Restore original header offset
    if (this._baseHeaderOffset !== null) {
      docStyle.setProperty("--header-offset", `${this._baseHeaderOffset}px`);
    }
  }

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
      <div
        class="topic-breadcrumb
          {{if this.topicController.editingTopic 'is-editing'}}"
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
        </div>
      </div>
    {{/if}}
  </template>
}
