import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import BasicTopicList from "discourse/components/basic-topic-list";
import BulkSelectHelper from "discourse/lib/bulk-select-helper";
import DLoadMore from "discourse/ui-kit/d-load-more";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import { followTrackingState } from "../lib/follow-tracking-state";
import { listCategories } from "../lib/list-categories";
import DockLoadError from "./dock-load-error";
import ListFilters from "./list-filters";
import TopicsColumnViews from "./topics-column-views";

const TRACKED_VIEWS = ["new", "unread"];

/**
 * @component TopicsColumn
 * A topic list in a narrow column beside a topic (topic-split.gjs): the last
 * list viewed (topics-column.js), with the list bar's filters to change it.
 */
export default class TopicsColumn extends Component {
  @service currentUser;
  @service topicTrackingState;
  @service topicsColumn;

  bulkSelectHelper = new BulkSelectHelper(this);

  constructor() {
    super(...arguments);
    this.topicsColumn.ensureList();
    followTrackingState(this, () => this.list?.topics);
  }

  get list() {
    return this.topicsColumn.list;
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
    return this.topicsColumn.state;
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
    this.topicsColumn.filter({ category, noSubcategories });
  }

  @action
  pickTag(tag) {
    this.topicsColumn.filter({ tag });
  }

  @action
  pickView(view, subset = null) {
    this.topicsColumn.filter({ view, subset });
  }

  @action
  loadMore() {
    this.list?.loadMore();
  }

  <template>
    <div class="topics-column" ...attributes>
      <div class="topics-column__filters">
        <ListFilters
          @categories={{this.categories}}
          @category={{this.state.category}}
          @noSubcategories={{this.state.noSubcategories}}
          @onPickCategory={{this.pickCategory}}
          @onPickTag={{this.pickTag}}
          @tag={{this.tag}}
        />
        <span class="topic-breadcrumb__divider"></span>
        <TopicsColumnViews @onPick={{this.pickView}} @state={{this.state}} />
      </div>
      <div
        class={{dConcatClass
          "topics-column__body"
          (if this.topicsColumn.loading "is-loading")
        }}
      >
        {{#if this.topicsColumn.failed}}
          <DockLoadError @onRetry={{this.topicsColumn.retry}} />
        {{else if this.list}}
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
