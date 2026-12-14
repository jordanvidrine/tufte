import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { service } from "@ember/service";
import UserStream from "discourse/components/user-stream";
import DEmptyState from "discourse/ui-kit/d-empty-state";
import { i18n } from "discourse-i18n";

/**
 * @component DraftsColumn
 * The user's drafts in the notifications column, as their drafts page lists
 * them, resumed or removed from their rows.
 */
export default class DraftsColumn extends Component {
  @service appEvents;
  @service notificationsDock;

  constructor() {
    super(...arguments);
    // As the drafts page, which reloads once one is deleted
    this.appEvents.on("draft:destroyed", this.notificationsDock.loadDrafts);
    registerDestructor(this, () => {
      this.appEvents.off("draft:destroyed", this.notificationsDock.loadDrafts);
    });
  }

  get stream() {
    return this.notificationsDock.drafts;
  }

  <template>
    <div class="topics-column drafts-column">
      <div class="topics-column__body">
        {{#if this.stream.noContent}}
          {{#unless this.stream.loading}}
            <DEmptyState
              @body={{i18n "user_activity.no_drafts_body"}}
              @title={{i18n "user_activity.no_drafts_title"}}
            />
          {{/unless}}
        {{/if}}
        {{#if this.stream}}
          <UserStream @stream={{this.stream}} />
        {{else}}
          <div class="spinner"></div>
        {{/if}}
      </div>
    </div>
  </template>
}
