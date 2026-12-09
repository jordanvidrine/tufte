import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { schedule, scheduleOnce } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";
import { isAppFrame } from "../lib/app-frame";

/**
 * The frame's inset in whole pixels. `--app-frame-inset` is a registered
 * custom property (app-frame.scss), so it computes to pixels whatever units
 * the stylesheet uses, and to 0 where the frame is off.
 */
function frameInset() {
  const value = getComputedStyle(document.body).getPropertyValue(
    "--app-frame-inset"
  );
  return Math.floor(parseFloat(value)) || 0;
}

/**
 * @component HiddenHeader
 * Stands in for the site header the app frame hides: a reopen button while
 * the sidebar is collapsed, and core's user menu shortcut, which reopens the
 * sidebar and opens its bell.
 */
export default class HiddenHeader extends Component {
  @service appEvents;
  @service header;

  /**
   * Core only writes its offsets when they change, and an unset offset equals
   * a hidden header's zero, so they are seeded here. This render read them,
   * so the writes wait for it to finish.
   *
   * The frame inset goes with the hidden header, so teardown clears it.
   */
  seedOffsets = modifier(() => {
    scheduleOnce("afterRender", this, this.#applyOffsets);
    return () => scheduleOnce("afterRender", this.header, "setFrameInset", 0);
  });

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this._onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this._onKeyboardTrigger);
    });
  }

  get headerHidden() {
    return isAppFrame(getOwner(this));
  }

  get sidebarCollapsed() {
    return this.headerHidden && !this.#applicationController.showSidebar;
  }

  get #applicationController() {
    return getOwner(this).lookup("controller:application");
  }

  // Core's header owns the sidebar toggle and keeps working while hidden.
  @action
  reopenSidebar() {
    this.appEvents.trigger("header:keyboard-trigger", { type: "hamburger" });
  }

  #applyOffsets() {
    if (this.isDestroying || this.isDestroyed) {
      return;
    }
    this.header.headerOffset = 0;
    this.header.mainOutletOffset = 0;
    document.documentElement.style.setProperty("--main-outlet-offset", "0px");
    this.header.setFrameInset(frameInset());
  }

  // Core has already opened its user menu in the hidden header, so close it
  // and open the sidebar's bell instead.
  @bind
  _onKeyboardTrigger({ type }) {
    if (!this.sidebarCollapsed) {
      return;
    }

    if (type === "user") {
      this.header.userVisible = false;
      this.reopenSidebar();
      schedule("afterRender", () => {
        document.querySelector(".sidebar-user-panel__notifications")?.click();
      });
    }
  }

  <template>
    {{#if this.headerHidden}}
      {{bodyClass "has-app-frame"}}
      <span hidden {{this.seedOffsets}}></span>

      {{#if this.sidebarCollapsed}}
        <DButton
          @action={{this.reopenSidebar}}
          @icon="tufte-sidebar"
          @title="sidebar.title"
          aria-controls="d-sidebar"
          aria-expanded="false"
          class="btn-transparent sidebar-reopen"
        />
      {{/if}}
    {{/if}}
  </template>
}
