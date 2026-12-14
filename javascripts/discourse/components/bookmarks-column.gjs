import Component from "@glimmer/component";
import { service } from "@ember/service";
import BookmarkList from "discourse/components/bookmark-list";

/**
 * @component BookmarksColumn
 * The user's bookmarks, as on their activity page, in the notifications card
 * (notifications-dock.gjs).
 */
export default class BookmarksColumn extends Component {
  @service notificationsDock;

  reload = () => this.dock.loadBookmarks(true);

  get dock() {
    return this.notificationsDock;
  }

  <template>
    <div class="topics-column bookmarks-column">
      <div class="topics-column__body">
        {{#if this.dock.bookmarks}}
          <BookmarkList
            @content={{this.dock.bookmarks}}
            @loadMore={{this.dock.loadMoreBookmarks}}
            @loadingMore={{this.dock.loadingMoreBookmarks}}
            @reload={{this.reload}}
          />
        {{else}}
          <div class="spinner"></div>
        {{/if}}
      </div>
    </div>
  </template>
}
