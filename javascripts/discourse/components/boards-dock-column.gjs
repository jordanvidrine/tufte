import Component from "@glimmer/component";
import { array, fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { next, schedule } from "@ember/runloop";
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
// The board's own placeholder for a card on its way
const PLACEHOLDER = "discourse-boards-column__drop-indicator";
// How near the board's edge a dragged topic scrolls it to the next column
const EDGE = 48;

// The viewer's modals that point the address bar at the board
const URL_MODALS =
  ".discourse-boards-card-detail-modal, .discourse-boards-board-settings-modal";

/**
 * @component BoardsDockColumn
 * The boards the user can see, in the notifications card
 * (activity-dock.gjs), and the one picked, shown by the boards plugin's
 * own viewer. The board shows as many of its columns as the card's width
 * fits (dock.scss). A topic dragged from a topic list onto one of its
 * columns is added where it's dropped, or first in a column sorted by
 * recency.
 */
export default class BoardsDockColumn extends Component {
  @service dockBoards;
  @service router;

  // The viewer points the address bar at a card or the board's settings
  // while open, and at the board after, as on the board's page. Here the page stays where it was.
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
    const isUrlModal = (node) =>
      node.nodeType === Node.ELEMENT_NODE &&
      (node.matches(URL_MODALS) || !!node.querySelector(URL_MODALS));
    const observer = new MutationObserver((records) => {
      if (
        records.some((record) =>
          [...record.addedNodes, ...record.removedNodes].some(isUrlModal)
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

  // Whether the user last pressed or typed in the board, or in one of its
  // menus (float-kit's, outside the column): a composer it opens then floats
  noteInteractions = modifier((element) => {
    const note = (event) => {
      this.dockBoards.inBoard =
        element.contains(event.target) ||
        !!event.target.closest?.('[data-identifier^="boards-"]');
    };
    document.addEventListener("pointerdown", note, true);
    document.addEventListener("keydown", note, true);
    return () => {
      document.removeEventListener("pointerdown", note, true);
      document.removeEventListener("keydown", note, true);
      this.dockBoards.inBoard = false;
    };
  });

  // Native drag and drop: the board's own only takes its cards
  acceptTopics = modifier((element) => {
    let column = null;
    let scrolledAt = 0;
    const placeholder = document.createElement("div");
    placeholder.className = PLACEHOLDER;

    // As the board's own drag does: the cards slide from where they were
    const slide = (cards, change) => {
      const { animateCardReorder, captureCardRects } = this.dock.plugin;
      const rects = captureCardRects?.(cards);
      change();
      if (rects) {
        animateCardReorder?.(cards, rects);
      }
    };

    const removePlaceholder = ({ animate = false } = {}) => {
      const cards = placeholder.parentElement;
      if (!cards) {
        return;
      }
      const remove = () => {
        cards
          .querySelector(".discourse-boards-column__empty")
          ?.removeAttribute("hidden");
        placeholder.remove();
      };
      if (animate) {
        slide(cards, remove);
      } else {
        remove();
      }
    };

    // Where the pointer is, or the top of a column sorted by recency, where
    // new cards always go
    const showPlaceholder = (target, event) => {
      const cards = target.querySelector(".discourse-boards-column__cards");
      if (!cards) {
        removePlaceholder();
        return;
      }
      if (placeholder.parentElement !== cards) {
        removePlaceholder({ animate: true });
        cards
          .querySelector(".discourse-boards-column__empty")
          ?.setAttribute("hidden", "");
        const card = cards.querySelector(".discourse-boards-card");
        placeholder.style.height = card ? `${card.offsetHeight}px` : "";
      }
      const before = this.#landingBefore(target, cards, event.clientY);
      if (
        placeholder.parentElement !== cards ||
        placeholder.nextElementSibling !== before
      ) {
        slide(cards, () => cards.insertBefore(placeholder, before));
      }
    };

    const highlight = (target, event) => {
      if (target !== column) {
        column?.classList.remove(DRAG_TARGET);
        target?.classList.add(DRAG_TARGET);
        column = target;
      }
      if (target) {
        showPlaceholder(target, event);
      } else {
        removePlaceholder({ animate: true });
      }
    };

    // A row drags as a whole, but only while there's a board to drop it on,
    // as a draggable row's text can't be selected
    const grab = (event) => {
      if (!this.#writable) {
        return;
      }
      const row = event.target.closest?.(".topic-list-item[data-topic-id]");
      if (row && !event.target.closest("button, input, label, .select-kit")) {
        row.draggable = true;
      }
    };
    const release = () => {
      document
        .querySelectorAll(".topic-list-item[draggable]")
        .forEach((row) => row.removeAttribute("draggable"));
      if (column) {
        highlight(null);
      }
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
      if (!this.#writable || !event.dataTransfer.types.includes(TOPIC_TYPE)) {
        return;
      }
      event.preventDefault();
      scrollAtEdge(event);
      const target = columnAt(event);
      event.dataTransfer.dropEffect = target ? "copy" : "none";
      highlight(target, event);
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
      const target = this.#writable ? columnAt(event) : null;
      if (!target) {
        highlight(null);
        return;
      }
      event.preventDefault();
      target.classList.remove(DRAG_TARGET);
      column = null;
      const topicId = parseInt(event.dataTransfer.getData(TOPIC_TYPE), 10);
      // The placeholder stays until the card takes its place
      this.dock
        .addTopic(topicId, parseInt(target.dataset.columnId, 10), {
          ...this.#placement(target, placeholder, topicId),
          onAdded: (card) => {
            // As the board's own viewer moves a card it's told of
            element
              .querySelector(".discourse-boards-board-viewer")
              ?.dispatchEvent(
                new CustomEvent("boards:card-moved", { detail: card })
              );
            schedule("afterRender", removePlaceholder);
          },
        })
        .then((added) => added || removePlaceholder({ animate: true }));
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
      removePlaceholder();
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

  get #writable() {
    return !!this.dock.model?.board?.canWrite;
  }

  // Whether the column sorts its cards by recency, where a new card always
  // goes first: told by the plugin's own sort, from the column as shown,
  // which follows edits to it
  #ordersByRecency(columnEl) {
    const column = { default_sort: columnEl.dataset.defaultSort };
    const [first] = this.dock.plugin.sortCardsForColumn(column, [
      { id: 1, position: 1, recency_at: new Date(0).toISOString() },
      { id: 2, position: 2, recency_at: new Date().toISOString() },
    ]);
    return first.id === 2;
  }

  // The card a new one lands before, or null for the end of the column
  #landingBefore(columnEl, cards, clientY) {
    if (this.#ordersByRecency(columnEl)) {
      return cards.querySelector(
        ".discourse-boards-card, .discourse-boards-column__show-all"
      );
    }
    return (
      [...cards.querySelectorAll(".discourse-boards-card")].find((card) => {
        const rect = card.getBoundingClientRect();
        return clientY < rect.top + rect.height / 2;
      }) ?? null
    );
  }

  // Where the placeholder sits, as the API places a card. A topic already
  // in the column keeps its card, which can't follow itself: it's moved, or
  // left where it is.
  #placement(columnEl, placeholder, topicId) {
    const own = columnEl.querySelector(
      `.discourse-boards-card[data-topic-id="${topicId}"]`
    );
    const cardId = own ? parseInt(own.dataset.cardId, 10) : null;
    if (this.#ordersByRecency(columnEl)) {
      return { cardId, unchanged: !!own };
    }
    const isOther = (el) =>
      el.matches(".discourse-boards-card") &&
      parseInt(el.dataset.topicId, 10) !== topicId;
    const otherBefore = (el) => {
      let previous = el.previousElementSibling;
      while (previous && !isOther(previous)) {
        previous = previous.previousElementSibling;
      }
      return previous ? parseInt(previous.dataset.cardId, 10) : null;
    };
    const afterCardId = otherBefore(placeholder);
    const unchanged = !!own && otherBefore(own) === afterCardId;
    if (afterCardId) {
      return { cardId, unchanged, afterCardId };
    }
    const hasOthers = [...(placeholder.parentElement?.children ?? [])].some(
      isOther
    );
    return { cardId, unchanged, first: hasOthers };
  }

  <template>
    <div class="topics-column boards-dock-column">
      {{#if this.dock.boardId}}
        {{#if this.dock.model}}
          <div
            class="boards-dock-column__board"
            {{this.keepPageUrl}}
            {{this.acceptTopics}}
            {{this.noteInteractions}}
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
