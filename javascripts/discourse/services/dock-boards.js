import { tracked } from "@glimmer/tracking";
import Service, { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { bind } from "discourse/lib/decorators";
import { i18n } from "discourse-i18n";
import { boardsPlugin } from "../lib/boards-plugin";

/**
 * Boards for the activity column (boards-dock-column.gjs): the open boards
 * the user can see, as the boards page lists them, or the one opened.
 */
export default class DockBoards extends Service {
  @service currentUser;
  @service messageBus;
  @service modal;
  @service toasts;

  @tracked boardId = null;
  @tracked failed = false;

  /** @type {object[] | null} */
  @tracked list = null;

  @tracked model = null;

  /**
   * Whether the user last pressed or typed in the board shown
   * (boards-dock-column.gjs). A composer opened from it floats
   * (composer-dock.js).
   */
  inBoard = false;

  // The boards plugin adds `can_see_any_boards` to the current user
  get available() {
    return !!this.currentUser?.can_see_any_boards && !!boardsPlugin();
  }

  get plugin() {
    return boardsPlugin();
  }

  @bind
  load() {
    return this.boardId ? this.open(this.boardId) : this.loadList();
  }

  @bind
  async loadList() {
    try {
      const data = await ajax("/boards/api/boards.json");
      this.list = data.boards.filter((board) => !board.archived);
      this.failed = false;
    } catch {
      this.failed = true;
    }
  }

  /**
   * Shows a board, loaded as its page's route loads it.
   *
   * @param {number} id
   */
  @bind
  async open(id) {
    const { Board, sortCardsForColumn } = this.plugin;
    this.boardId = id;
    this.model = null;
    try {
      const data = await ajax(`/boards/api/boards/${id}.json`);
      const model = await Board.createPayload(data);
      model.board.columns = model.board.columns.map((column) => {
        column.cards = sortCardsForColumn(column, column.cards || []);
        return column;
      });
      if (this.boardId === id) {
        this.model = model;
      }
    } catch (error) {
      if (this.boardId === id) {
        this.showList();
      }
      popupAjaxError(error);
    }
  }

  @bind
  showList() {
    this.boardId = null;
    this.model = null;
    this.loadList();
  }

  /**
   * Adds a topic to a column of the board shown, as the topic's own "Add to
   * board" menu does: asking first to fix what the board requires of its
   * topics, where the topic falls short.
   *
   * @param {number} topicId
   * @param {number} columnId
   * @param {object} [placement] - Where in the column the card goes.
   * @param {number} [placement.afterCardId] - The card it follows.
   * @param {boolean} [placement.first] - At the top instead, before the
   *   column's first card.
   * @param {number} [placement.cardId] - The topic's card already in the
   *   column, moved instead: adding it again would redo the column's changes
   *   to the topic.
   * @param {boolean} [placement.unchanged] - Whether that card is already
   *   where it's dropped.
   * @param {(card: object) => void} [placement.onAdded] - Given the card once
   *   it's in place, to show: the board shown isn't told of it otherwise.
   * @returns {Promise<boolean>} False when no card is on its way.
   */
  @bind
  async addTopic(topicId, columnId, placement = {}) {
    const board = this.model?.board;
    if (!board) {
      return false;
    }
    try {
      const column = await this.#column(board, columnId);
      if (!column) {
        return false;
      }
      const cardId =
        placement.cardId ??
        column.cards?.find((card) => card.topic_id === topicId)?.id;
      if (cardId) {
        return placement.unchanged || !placement.cardId
          ? false
          : await this.#moveCard(board, column, cardId, placement);
      }
      const check = await ajax(
        `/boards/api/boards/${board.id}/check-constraint-mismatches`,
        { type: "PUT", data: { topic_id: topicId, target_column_id: columnId } }
      );
      if (check.constraints_need_fixing) {
        this.modal.show(this.plugin.ConstraintFixModal, {
          model: {
            topic: { id: topicId },
            board,
            column,
            mismatches: {
              needsTags: check.tags_needed.length > 0,
              needsCategory: check.categories_needed.length > 0,
              boardTagNames: check.tags_needed,
              boardCategoryIds: check.categories_needed,
            },
            onConfirm: (fix) =>
              this.#addCard(board, column, topicId, placement, fix),
          },
        });
        // Added only once the fix is confirmed, if it is
        return false;
      }
      return await this.#addCard(board, column, topicId, placement);
    } catch (error) {
      popupAjaxError(error);
      return false;
    }
  }

  // A column added in the board's viewer since the board loaded is read
  // again: the viewer keeps its columns to itself
  async #column(board, columnId) {
    const find = () => this.model?.columns.find(({ id }) => id === columnId);
    if (!find()) {
      const data = await ajax(`/boards/api/boards/${board.id}.json`);
      if (this.model?.board === board) {
        this.model.columns = data.columns ?? [];
      }
    }
    return find();
  }

  async #moveCard(board, column, cardId, { afterCardId, first, onAdded }) {
    if (!afterCardId && !first) {
      return false;
    }
    try {
      const { card } = await ajax(
        `/boards/api/boards/${board.id}/cards/${cardId}`,
        {
          type: "PUT",
          data: {
            client_id: this.messageBus.clientId,
            card: { column_id: column.id, after_card_id: afterCardId ?? null },
          },
        }
      );
      if (!card) {
        return false;
      }
      onAdded?.(card);
      return true;
    } catch (error) {
      popupAjaxError(error);
      return false;
    }
  }

  // A new topic card always goes at the end; it's then moved where it was
  // asked for. With `onAdded`, the board shown is handed the card in its
  // place instead of hearing of it, which would show it at the end first.
  async #addCard(
    board,
    column,
    topicId,
    { afterCardId, first, onAdded } = {},
    constraintFix = null
  ) {
    const clientId = onAdded ? { client_id: this.messageBus.clientId } : {};
    const data = {
      ...clientId,
      card: { column_id: column.id, topic_id: topicId },
    };
    if (constraintFix) {
      data.constraint_fix = constraintFix;
    }
    try {
      const url = `/boards/api/boards/${board.id}/cards`;
      let { card } = await ajax(url, { type: "POST", data });
      if ((afterCardId || first) && card) {
        // A blank `after_card_id` is the API's top of the column. Failing,
        // the card stays at the end, and still shows there.
        try {
          ({ card } = await ajax(`${url}/${card.id}`, {
            type: "PUT",
            data: {
              ...clientId,
              card: {
                column_id: column.id,
                after_card_id: afterCardId ?? null,
              },
            },
          }));
        } catch (error) {
          popupAjaxError(error);
        }
      }
      if (!card) {
        return false;
      }
      onAdded?.(card);
      this.toasts.success({
        duration: "short",
        data: {
          message: i18n("boards.board.added_topic_to_board", {
            boardName: board.unicode_name,
            columnName: column.unicode_title,
          }),
        },
      });
      return true;
    } catch (error) {
      popupAjaxError(error);
      return false;
    }
  }
}
