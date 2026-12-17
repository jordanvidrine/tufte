import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { on } from "@ember/modifier";
import { action, get } from "@ember/object";
import { service } from "@ember/service";
import UserStream from "discourse/components/user-stream";
import discourseLater from "discourse/lib/later";
import Composer from "discourse/models/composer";
import DEmptyState from "discourse/ui-kit/d-empty-state";
import { i18n } from "discourse-i18n";
import DockLoadError from "./dock-load-error";

/**
 * @component DraftsColumn
 * The user's drafts in the notifications column, as their drafts page lists
 * them, resumed or removed from their rows. A minimized draft is put away
 * for the one chosen rather than offered for discarding, as it's saved.
 */
export default class DraftsColumn extends Component {
  @service appEvents;
  @service composer;
  @service dockDrafts;

  #handingOver = false;
  #switching = false;

  constructor() {
    super(...arguments);
    // As the drafts page, which reloads once one is deleted
    this.appEvents.on("draft:destroyed", this.dockDrafts.load);
    registerDestructor(this, () => {
      this.appEvents.off("draft:destroyed", this.dockDrafts.load);
    });
  }

  get stream() {
    return this.dockDrafts.stream;
  }

  // Before core's own handler, which would ask to discard a minimized draft
  @action
  beforeResume(event) {
    const button = event.target.closest(".resume-draft, .draft-title");
    const model = this.composer.model;
    if (
      !button ||
      this.#handingOver ||
      get(model ?? {}, "composeState") !== Composer.DRAFT
    ) {
      return;
    }
    if (this.#switching) {
      event.preventDefault();
      event.stopPropagation();
      return;
    }

    const rows = [...event.currentTarget.querySelectorAll(".post-list-item")];
    const row = button.closest(".post-list-item");
    const draft = this.stream.content[rows.indexOf(row)];
    if (draft?.draft_key === model.draftKey) {
      event.preventDefault();
      event.stopPropagation();
      this.composer.unshrink();
      return;
    }
    // Core closes a clean draft itself, and asks about one that can't be saved
    if (!model.anyDirty || model.disableDrafts) {
      return;
    }
    event.preventDefault();
    event.stopPropagation();
    this.#switchFrom(model, button);
  }

  // The draft is put away only once its latest text is saved. One that
  // fails to save stays, showing why; one that can't be saved is core's.
  async #switchFrom(model, button) {
    this.#switching = true;
    let saved;
    try {
      saved = await this.#saveLatest(model);
    } finally {
      this.#switching = false;
    }
    if (this.composer.model !== model || this.isDestroying) {
      return;
    }
    if (saved === false) {
      this.composer.unshrink();
      return;
    }
    if (saved) {
      // As core's save and close, less the save already made
      this.composer.skipAutoSave = true;
      model.clearState();
      this.composer.close();
      this.appEvents.trigger("composer:cancelled");
      this.composer.skipAutoSave = false;
    }
    if (button.isConnected) {
      this.#handingOver = true;
      try {
        button.click();
      } finally {
        this.#handingOver = false;
      }
    }
  }

  // A save on its way holds an earlier revision. Core keeps a failed save's
  // reason on the draft rather than rejecting.
  async #saveLatest(model) {
    while (model.draftSaving) {
      await new Promise((resolve) => discourseLater(resolve, 100));
    }
    if (!model.canSaveDraft) {
      return null;
    }
    await model.saveDraft();
    return !model.draftStatus && !model.draftConflictUser;
  }

  <template>
    {{! Catches clicks on the rows' own buttons on their way in }}
    {{! template-lint-disable no-invalid-interactive }}
    <div
      class="topics-column drafts-column"
      {{on "click" this.beforeResume capture=true}}
    >
      <div class="topics-column__body">
        {{#if this.dockDrafts.failed}}
          <DockLoadError @onRetry={{this.dockDrafts.load}} />
        {{else if this.stream.noContent}}
          {{#unless this.stream.loading}}
            <DEmptyState
              @body={{i18n "user_activity.no_drafts_body"}}
              @title={{i18n "user_activity.no_drafts_title"}}
            />
          {{/unless}}
        {{/if}}
        {{#if this.stream}}
          <UserStream @stream={{this.stream}} />
        {{else}}{{#unless this.dockDrafts.failed}}
            <div class="spinner"></div>
          {{/unless}}{{/if}}
      </div>
    </div>
  </template>
}
