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
  @service modal;
  @service toasts;

  @tracked boardId = null;
  @tracked failed = false;

  /** @type {object[] | null} */
  @tracked list = null;

  @tracked model = null;

  // The boards plugin adds `can_see_any_boards` to the current user
  get available() {
    return !!this.currentUser?.can_see_any_boards && !!boardsPlugin();
  }

  get plugin() {
    return boardsPlugin();
  }

  /** Back on the board last shown, or the list. */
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
   */
  @bind
  async addTopic(topicId, columnId) {
    const board = this.model?.board;
    const column = this.model?.columns.find(({ id }) => id === columnId);
    if (!board || !column) {
      return;
    }
    try {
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
            onConfirm: (fix) => this.#addCard(board, column, topicId, fix),
          },
        });
      } else {
        await this.#addCard(board, column, topicId);
      }
    } catch (error) {
      popupAjaxError(error);
    }
  }

  // Sent without the message bus's client id, so the board shown hears of
  // the card and adds it
  async #addCard(board, column, topicId, constraintFix = null) {
    const data = { card: { column_id: column.id, topic_id: topicId } };
    if (constraintFix) {
      data.constraint_fix = constraintFix;
    }
    try {
      await ajax(`/boards/api/boards/${board.id}/cards`, {
        type: "POST",
        data,
      });
      this.toasts.success({
        duration: "short",
        data: {
          message: i18n("boards.board.added_topic_to_board", {
            boardName: board.unicode_name,
            columnName: column.unicode_title,
          }),
        },
      });
    } catch (error) {
      popupAjaxError(error);
    }
  }
}
