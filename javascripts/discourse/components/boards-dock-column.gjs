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
import DockLoadError from "./dock-load-error";

const TOPIC_TYPE = "application/x-discourse-topic";
const DRAG_TARGET = "discourse-boards-column--drag-target";
// How near the board's edge a dragged topic scrolls it to the next column
const EDGE = 48;

const CARD_MODAL = ".discourse-boards-card-detail-modal";

/**
 * @component BoardsDockColumn
 * The boards the user can see, in the notifications card
 * (activity-dock.gjs), and the one picked, shown by the boards plugin's
 * own viewer. The board shows as many of its columns as the card's width
 * fits (dock.scss). A topic dragged from a topic list onto one of its
 * columns is added to the end of that column.
 */
export default class BoardsDockColumn extends Component {
  @service dockBoards;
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
    const isCardModal = (node) =>
      node.nodeType === Node.ELEMENT_NODE &&
      (node.matches(CARD_MODAL) || !!node.querySelector(CARD_MODAL));
    const observer = new MutationObserver((records) => {
      if (
        records.some((record) =>
          [...record.addedNodes, ...record.removedNodes].some(isCardModal)
        )
      ) {
        restore();
      }
    });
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

  // Native drag and drop: the board's own only takes its cards
  acceptTopics = modifier((element) => {
    let column = null;
    let scrolledAt = 0;

    const highlight = (target) => {
      if (target !== column) {
        column?.classList.remove(DRAG_TARGET);
        target?.classList.add(DRAG_TARGET);
        column = target;
      }
    };

    // A row drags as a whole, but only while there's a board to drop it on,
    // as a draggable row's text can't be selected
    const grab = (event) => {
      const row = event.target.closest?.(".topic-list-item[data-topic-id]");
      if (row && !event.target.closest("button, input, label, .select-kit")) {
        row.draggable = true;
      }
    };
    const release = () => {
      document
        .querySelectorAll(".topic-list-item[draggable]")
        .forEach((row) => row.removeAttribute("draggable"));
      highlight(null);
    };

    const start = (event) => {
      const row = event.target.closest?.(".topic-list-item[data-topic-id]");
      if (!row) {
        return;
      }
      event.dataTransfer.setData(TOPIC_TYPE, row.dataset.topicId);
      const link = row.querySelector("a.raw-topic-link");
      if (link && !event.dataTransfer.types.includes("text/uri-list")) {
        event.dataTransfer.setData("text/uri-list", link.href);
      }
      event.dataTransfer.effectAllowed = "copyLink";
    };

    const columnAt = (event) =>
      event.dataTransfer.types.includes(TOPIC_TYPE)
        ? event.target.closest(".discourse-boards-column[data-column-id]")
        : null;

    // With a column or two in view, the board scrolls to the next as a
    // topic nears its edge
    const scrollAtEdge = (event) => {
      const board = element.querySelector(".discourse-boards-board-container");
      const rect = board?.getBoundingClientRect();
      if (!rect || Date.now() - scrolledAt < 600) {
        return;
      }
      const direction =
        event.clientX < rect.left + EDGE
          ? -1
          : event.clientX > rect.right - EDGE
            ? 1
            : 0;
      if (direction) {
        scrolledAt = Date.now();
        const step = board.querySelector(".discourse-boards-column");
        board.scrollBy({
          left: direction * (step?.offsetWidth ?? rect.width),
          behavior: "smooth",
        });
      }
    };

    const over = (event) => {
      if (!event.dataTransfer.types.includes(TOPIC_TYPE)) {
        return;
      }
      event.preventDefault();
      scrollAtEdge(event);
      const target = columnAt(event);
      event.dataTransfer.dropEffect = target ? "copy" : "none";
      highlight(target);
    };

    // Chrome often leaves `relatedTarget` out, so the pointer is checked
    const leave = (event) => {
      const rect = element.getBoundingClientRect();
      const { clientX: x, clientY: y } = event;
      if (
        x <= rect.left ||
        x >= rect.right ||
        y <= rect.top ||
        y >= rect.bottom
      ) {
        highlight(null);
      }
    };

    const drop = (event) => {
      const target = columnAt(event);
      highlight(null);
      if (!target) {
        return;
      }
      event.preventDefault();
      this.dock.addTopic(
        parseInt(event.dataTransfer.getData(TOPIC_TYPE), 10),
        parseInt(target.dataset.columnId, 10)
      );
    };

    document.addEventListener("pointerdown", grab, true);
    document.addEventListener("pointerup", release, true);
    document.addEventListener("dragstart", start);
    document.addEventListener("dragend", release);
    element.addEventListener("dragenter", over);
    element.addEventListener("dragover", over);
    element.addEventListener("dragleave", leave);
    element.addEventListener("drop", drop);
    return () => {
      document.removeEventListener("pointerdown", grab, true);
      document.removeEventListener("pointerup", release, true);
      document.removeEventListener("dragstart", start);
      document.removeEventListener("dragend", release);
      element.removeEventListener("dragenter", over);
      element.removeEventListener("dragover", over);
      element.removeEventListener("dragleave", leave);
      element.removeEventListener("drop", drop);
      release();
    };
  });

  get dock() {
    return this.dockBoards;
  }

  get loaded() {
    return this.dock.list !== null;
  }

  get viewer() {
    return this.dock.plugin?.BoardViewer;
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
    this.dock.open(board.id);
  }

  <template>
    <div class="topics-column boards-dock-column">
      {{#if this.dock.boardId}}
        {{#if this.dock.model}}
          <div
            class="boards-dock-column__board"
            {{this.keepPageUrl}}
            {{this.acceptTopics}}
          >
            {{! Made anew for each board, as the board's page does }}
            {{#each (array this.dock.model) as |model|}}
              <this.viewer @model={{model}} />
            {{/each}}
          </div>
        {{else}}
          <div class="spinner"></div>
        {{/if}}
      {{else}}
        <div class="topics-column__body">
          {{#if this.dock.list.length}}
            <ul class="boards-dock-column__list">
              {{#each this.dock.list as |board|}}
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
          {{else if this.dock.failed}}
            <DockLoadError @onRetry={{this.dock.loadList}} />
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
