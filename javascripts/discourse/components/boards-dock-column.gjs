import Component from "@glimmer/component";
import { array, fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import getURL from "discourse/lib/get-url";
import { wantsNewWindow } from "discourse/lib/intercept-click";
import DiscourseURL from "discourse/lib/url";
import DEmptyState from "discourse/ui-kit/d-empty-state";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import { boardsModule } from "../lib/boards-plugin";

/**
 * @component BoardsDockColumn
 * The boards the user can see, in the notifications card
 * (notifications-dock.gjs), and the one picked, shown by the boards plugin's
 * own viewer. The board shows as many of its columns as the card's width
 * fits (dock.scss).
 */
export default class BoardsDockColumn extends Component {
  @service notificationsDock;
  @service router;

  // The viewer points the address bar at a card while it's open, and at the
  // board after, as on the board's page. Here the page stays where it was.
  keepPageUrl = modifier(() => {
    let home = this.router.currentURL;
    const remember = () => (home = this.router.currentURL);
    const restore = () =>
      next(() =>
        next(() => {
          const onBoardPage =
            this.router.currentRouteName?.startsWith("boardsBoard");
          if (!onBoardPage && this.router.currentURL !== home) {
            DiscourseURL.replaceState(home);
          }
        })
      );
    const observer = new MutationObserver(restore);
    const modals = document.querySelector(".modal-container");
    if (modals) {
      observer.observe(modals, { childList: true, subtree: true });
    }
    this.router.on("routeDidChange", remember);
    return () => {
      observer.disconnect();
      this.router.off("routeDidChange", remember);
    };
  });

  get dock() {
    return this.notificationsDock;
  }

  get loaded() {
    return this.dock.boardList !== null;
  }

  get viewer() {
    return boardsModule("components/boards-board-viewer")?.default;
  }

  @action
  boardUrl(board) {
    return getURL(`/boards/${board.slug}/${board.id}`);
  }

  @action
  openBoard(board, event) {
    if (wantsNewWindow(event)) {
      return;
    }
    event.preventDefault();
    this.dock.openBoard(board.id);
  }

  <template>
    <div class="topics-column boards-dock-column">
      {{#if this.dock.boardId}}
        {{#if this.dock.boardModel}}
          <div class="boards-dock-column__board" {{this.keepPageUrl}}>
            {{! Made anew for each board, as the board's page does }}
            {{#each (array this.dock.boardModel) as |model|}}
              <this.viewer @model={{model}} />
            {{/each}}
          </div>
        {{else}}
          <div class="spinner"></div>
        {{/if}}
      {{else}}
        <div class="topics-column__body">
          {{#if this.dock.boardList.length}}
            <ul class="boards-dock-column__list">
              {{#each this.dock.boardList as |board|}}
                <li class="boards-dock-column__item">
                  <a
                    class="boards-dock-column__link"
                    href={{this.boardUrl board}}
                    {{on "click" (fn this.openBoard board)}}
                  >
                    <span class="boards-dock-column__name">
                      {{board.unicode_name}}
                    </span>
                    {{#if board.description_excerpt}}
                      <span class="boards-dock-column__excerpt">
                        {{board.description_excerpt}}
                      </span>
                    {{/if}}
                    {{#if board.columns.length}}
                      <span class="boards-dock-column__columns">
                        {{#each board.columns as |column|}}
                          <span class="discourse-boards-column-pill">
                            {{#if column.icon}}
                              {{dIcon column.icon}}
                            {{/if}}
                            {{column.unicode_title}}
                          </span>
                        {{/each}}
                      </span>
                    {{/if}}
                  </a>
                </li>
              {{/each}}
            </ul>
          {{else if this.loaded}}
            <DEmptyState @title={{i18n (themePrefix "boards_column.empty")}} />
          {{else}}
            <div class="spinner"></div>
          {{/if}}
        </div>
      {{/if}}
    </div>
  </template>
}
