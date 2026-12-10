import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import SidebarSectionForm from "discourse/components/modal/sidebar-section-form";
import SectionLinkButton from "discourse/components/sidebar/section-link-button";
import { MAIN_PANEL } from "discourse/lib/sidebar/panels";
import { i18n } from "discourse-i18n";

/**
 * @component SidebarAddSection
 * Adding a custom section, as a row after the main panel's sections. Core
 * offers it in the sidebar's footer, which the user panel replaces.
 */
export default class SidebarAddSection extends Component {
  @service currentUser;
  @service modal;
  @service sidebarState;

  get show() {
    return this.currentUser && this.sidebarState.isCurrentPanel(MAIN_PANEL);
  }

  @action
  addSection() {
    this.modal.show(SidebarSectionForm);
  }

  <template>
    {{#if this.show}}
      <div class="sidebar-add-section">
        <SectionLinkButton
          @action={{this.addSection}}
          @icon="plus"
          @text={{i18n "sidebar.sections.custom.add"}}
        />
      </div>
    {{/if}}
  </template>
}
