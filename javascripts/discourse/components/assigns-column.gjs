import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import BasicTopicList from "discourse/components/basic-topic-list";
import DLoadMore from "discourse/ui-kit/d-load-more";

/**
 * @component AssignsColumn
 * The topics assigned to the user, as on their activity page, in the
 * notifications card (notifications-dock.gjs).
 */
export default class AssignsColumn extends Component {
  @service notificationsDock;

  get list() {
    return this.notificationsDock.assignsList;
  }

  @action
  loadMore() {
    this.list?.loadMore();
  }

  <template>
    <div class="topics-column assigns-column">
      <div class="topics-column__body">
        {{#if this.list}}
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
        {{else}}
          <div class="spinner"></div>
        {{/if}}
      </div>
    </div>
  </template>
}
