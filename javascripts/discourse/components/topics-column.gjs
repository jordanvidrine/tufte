import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import BasicTopicList from "discourse/components/basic-topic-list";
import BulkSelectHelper from "discourse/lib/bulk-select-helper";
import DButton from "discourse/ui-kit/d-button";
import DLoadMore from "discourse/ui-kit/d-load-more";
import { i18n } from "discourse-i18n";
import { listCategories } from "../lib/list-categories";
import ListFilters from "./list-filters";
import TopicsDockViews from "./topics-dock-views";

const TRACKED_VIEWS = ["new", "unread"];

/**
 * @component TopicsColumn
 * A topic list in a narrow column: the last list viewed (topics-dock.js),
 * with the list bar's filters to change it. In the topics card
 * (topics-dock.gjs) and beside a topic (topic-split.gjs).
 *
 * @param {Function} [onClose] - Shows a title row, with a close button that
 *   calls it. Without it the filters lead.
 */
export default class TopicsColumn extends Component {
  @service currentUser;
  @service topicTrackingState;
  @service topicsDock;

  bulkSelectHelper = new BulkSelectHelper(this);

  constructor() {
    super(...arguments);
    this.topicsDock.ensureList();
  }

  get list() {
    return this.topicsDock.list;
  }

  // As core's lists allow it: to manage topics, or to dismiss them
  get canBulkSelect() {
    return (
      this.currentUser?.canManageTopic ||
      (!!this.currentUser && TRACKED_VIEWS.includes(this.state.view))
    );
  }

  get categories() {
    return listCategories(this);
  }

  get state() {
    return this.topicsDock.state;
  }

  // As core's New and Unread lose what's been read, which they do by loading
  // again on the way back to them: the column stays, so it drops them itself
  get topics() {
    const topics = this.list?.topics ?? [];
    if (!TRACKED_VIEWS.includes(this.state.view)) {
      return topics;
    }

    this.topicTrackingState.messageCount;
    return topics.filter((topic) => {
      const state = this.topicTrackingState.findState(topic.id);
      return !(
        state?.last_read_post_number &&
        state.last_read_post_number >= state.highest_post_number
      );
    });
  }

  // Tags as the pickers take them, untagged included
  get tag() {
    const { tag } = this.state;
    return tag === "none" ? { name: "none" } : tag;
  }

  @action
  pickCategory(category, noSubcategories) {
    this.topicsDock.filter({ category, noSubcategories });
  }

  @action
  pickTag(tag) {
    this.topicsDock.filter({ tag });
  }

  @action
  pickView(view, subset = null) {
    this.topicsDock.filter({ view, subset });
  }

  @action
  loadMore() {
    this.list?.loadMore();
  }

  <template>
    <div class="topics-column" ...attributes>
      {{#if @onClose}}
        <div class="topics-column__header">
          <h2 class="topics-column__title">{{i18n
              (themePrefix "topics_dock.label")
            }}</h2>
          <DButton
            @action={{@onClose}}
            @icon="xmark"
            @title="close"
            class="btn-transparent no-text topics-column__close"
          />
        </div>
      {{/if}}
      <div class="topics-column__filters">
        <ListFilters
          @categories={{this.categories}}
          @category={{this.state.category}}
          @noSubcategories={{this.state.noSubcategories}}
          @onPickCategory={{this.pickCategory}}
          @onPickTag={{this.pickTag}}
          @tag={{this.tag}}
        />
        <TopicsDockViews @onPick={{this.pickView}} @state={{this.state}} />
      </div>
      <div class="topics-column__body">
        {{#if this.list}}
          <DLoadMore
            @action={{this.loadMore}}
            @enabled={{this.list.canLoadMore}}
            @isLoading={{this.list.loadingMore}}
            @root=".topics-column__body"
          >
            <BasicTopicList
              @bulkSelectHelper={{this.bulkSelectHelper}}
              @canBulkSelect={{this.canBulkSelect}}
              @showPosters={{false}}
              @topics={{this.topics}}
            />
          </DLoadMore>
        {{else}}
          <div class="spinner"></div>
        {{/if}}
      </div>
    </div>
  </template>
}
