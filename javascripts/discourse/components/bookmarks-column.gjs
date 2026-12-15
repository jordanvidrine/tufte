import Component from "@glimmer/component";
import { service } from "@ember/service";
import BookmarkList from "discourse/components/bookmark-list";
import { eq } from "discourse/truth-helpers";
import DEmptyState from "discourse/ui-kit/d-empty-state";
import { i18n } from "discourse-i18n";
import DockLoadError from "./dock-load-error";

/**
 * @component BookmarksColumn
 * The user's bookmarks, as on their activity page, in the notifications card
 * (notifications-dock.gjs).
 */
export default class BookmarksColumn extends Component {
  @service notificationsDock;

  get dock() {
    return this.notificationsDock;
  }

  // An empty list is falsy in templates
  get loaded() {
    return this.dock.bookmarks !== null;
  }

  <template>
    <div class="topics-column bookmarks-column">
      <div class="topics-column__body">
        {{#if (eq this.dock.failedView "bookmarks")}}
          <DockLoadError @onRetry={{this.dock.loadBookmarks}} />
        {{else if this.dock.bookmarks.length}}
          <BookmarkList
            @content={{this.dock.bookmarks}}
            @loadMore={{this.dock.loadMoreBookmarks}}
            @loadingMore={{this.dock.loadingMoreBookmarks}}
            @reload={{this.dock.loadBookmarks}}
          />
        {{else if this.loaded}}
          <DEmptyState
            @icon="bookmark"
            @title={{i18n "user.no_bookmarks_title"}}
          />
        {{else}}
          <div class="spinner"></div>
        {{/if}}
      </div>
    </div>
  </template>
}
