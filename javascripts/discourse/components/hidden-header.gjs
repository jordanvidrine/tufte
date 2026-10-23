import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { action, get } from "@ember/object";
import { getOwner } from "@ember/owner";
import { schedule, scheduleOnce } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { bind } from "discourse/lib/decorators";
import DButton from "discourse/ui-kit/d-button";

/**
 * @component HiddenHeader
 * On wide desktop the site header is hidden: the sidebar header carries the
 * logo, search, navigation and user menu. This stands in for what the header
 * still did there: a reopen button at the top left while the sidebar is
 * collapsed, and the keyboard shortcuts that opened the header's search and
 * user menu, which now reopen the sidebar and open its search menu or bell.
 *
 * Narrow desktop and mobile keep the header: there the sidebar is a slide-in
 * opened from it.
 */
/**
 * The frame's inset in whole pixels, like core's own offsets. It is a
 * registered custom property (app-frame.scss), so it computes to pixels
 * whatever units the stylesheet uses, and to 0 where the frame is off.
 */
function frameInset() {
  const value = getComputedStyle(document.body).getPropertyValue(
    "--app-frame-inset"
  );
  return Math.floor(parseFloat(value)) || 0;
}

export default class HiddenHeader extends Component {
  @service appEvents;
  @service header;
  @service navigationMenu;
  @service site;

  // Core measures its offsets from the header and only writes them when they
  // change, and an unset offset and a hidden header's zero compare equal, so
  // pages without the topic bar would be left with no offset at all. Seeded
  // here; core corrects them whenever something above the main outlet gives
  // them a real value. The values are tracked state that this render has
  // already read, so the write waits for the render to finish. The app
  // frame's inset goes with the hidden header, so it is cleared on teardown.
  seedOffsets = modifier(() => {
    scheduleOnce("afterRender", this, this.applyOffsets);
    return () => scheduleOnce("afterRender", this.header, "setFrameInset", 0);
  });

  constructor() {
    super(...arguments);
    this.appEvents.on("header:keyboard-trigger", this.onKeyboardTrigger);
    registerDestructor(this, () => {
      this.appEvents.off("header:keyboard-trigger", this.onKeyboardTrigger);
    });
  }

  applyOffsets() {
    if (this.isDestroying || this.isDestroyed) {
      return;
    }
    this.header.headerOffset = 0;
    this.header.mainOutletOffset = 0;
    document.documentElement.style.setProperty("--main-outlet-offset", "0px");
    this.header.setFrameInset(frameInset());
  }

  get applicationController() {
    return getOwner(this).lookup("controller:application");
  }

  // Core flips `narrowDesktopView` with a classic `set` on a property that
  // is not tracked, so it is read through `get` to follow window resizes.
  get headerHidden() {
    return (
      this.site.desktopView &&
      !get(this.site, "narrowDesktopView") &&
      !this.navigationMenu.isDesktopDropdownMode
    );
  }

  get sidebarCollapsed() {
    return this.headerHidden && !this.applicationController.showSidebar;
  }

  // Through core's header, which owns the sidebar's toggling and animation
  // and keeps working while hidden.
  @action
  reopenSidebar() {
    this.appEvents.trigger("header:keyboard-trigger", { type: "hamburger" });
  }

  // Core has already handled the event by now and opened its menu inside the
  // hidden header, so that is closed again and the sidebar opened instead.
  @bind
  onKeyboardTrigger({ type, event }) {
    if (!this.sidebarCollapsed) {
      return;
    }

    if (type === "user") {
      this.header.userVisible = false;
      this.reopenSidebar();
      schedule("afterRender", () => {
        document.querySelector(".sidebar-user-panel__notifications")?.click();
      });
    } else if (type === "search") {
      event?.preventDefault();
      this.reopenSidebar();
      schedule("afterRender", () => {
        document.querySelector(".sidebar-search-trigger")?.click();
      });
    }
  }

  <template>
    {{#if this.headerHidden}}
      {{bodyClass "no-site-header"}}
      <span hidden {{this.seedOffsets}}></span>

      {{#if this.sidebarCollapsed}}
        <DButton
          @action={{this.reopenSidebar}}
          @icon="bars"
          @title="sidebar.title"
          aria-controls="d-sidebar"
          aria-expanded="false"
          class="btn-transparent sidebar-reopen"
        />
      {{/if}}
    {{/if}}
  </template>
}
