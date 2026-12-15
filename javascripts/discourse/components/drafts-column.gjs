import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { on } from "@ember/modifier";
import { action, get } from "@ember/object";
import { service } from "@ember/service";
import UserStream from "discourse/components/user-stream";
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
    if (!button || get(model ?? {}, "composeState") !== Composer.DRAFT) {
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
    this.composer.saveAndCloseComposer();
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
