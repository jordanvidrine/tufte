import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import BasicTopicList from "discourse/components/basic-topic-list";
import DEmptyState from "discourse/ui-kit/d-empty-state";
import DLoadMore from "discourse/ui-kit/d-load-more";
import { i18n } from "discourse-i18n";
import { followTrackingState } from "../lib/follow-tracking-state";
import DockLoadError from "./dock-load-error";

/**
 * @component AssignsColumn
 * The topics assigned to the user, as on their activity page, in the
 * notifications card (activity-dock.gjs).
 */
export default class AssignsColumn extends Component {
  @service dockAssigns;

  constructor() {
    super(...arguments);
    followTrackingState(this, () => this.list?.topics);
  }

  get list() {
    return this.dockAssigns.list;
  }

  @action
  loadMore() {
    this.list?.loadMore();
  }

  <template>
    <div class="topics-column assigns-column">
      <div class="topics-column__body">
        {{#if this.dockAssigns.failed}}
          <DockLoadError @onRetry={{this.dockAssigns.load}} />
        {{else if this.list.topics.length}}
          <DLoadMore
            @action={{this.loadMore}}
            @enabled={{this.list.canLoadMore}}
            @isLoading={{this.list.loadingMore}}
            @root=".assigns-column .topics-column__body"
          >
            <BasicTopicList
              @showPosters={{false}}
              @topics={{this.list.topics}}
            />
          </DLoadMore>
        {{else if this.list}}
          <DEmptyState
            @icon="user-plus"
            @title={{i18n "user.no_assignments_title"}}
          />
        {{else}}
          <div class="spinner"></div>
        {{/if}}
      </div>
    </div>
  </template>
}
