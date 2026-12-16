import Component from "@glimmer/component";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";
import { i18n } from "discourse-i18n";
import { isAppFrame } from "../lib/app-frame";
import WidthPreference from "../lib/width-preference";
import FrameGutter from "./frame-gutter";

const SIDEBAR_MIN = 200;
const SIDEBAR_MAX = 480;
const DOCK_MIN = 320;

/**
 * @component FrameGutters
 * The resize handles in the app frame's gaps: after the sidebar, and before
 * the card beside the content, whichever it is, or a topic beside its list
 * (frame-gutters.scss).
 */
export default class FrameGutters extends Component {
  @service chatDock;
  @service composerDock;
  @service keyValueStore;
  @service activityDock;
  @service topicSplit;

  // On the body, as core's own value for it is set there
  sidebarWidth = new WidthPreference(this.keyValueStore, {
    key: "tufte_sidebar_width",
    property: "--d-sidebar-width",
    element: document.body,
  });

  // One width for whichever card is beside the content
  columnWidth = new WidthPreference(this.keyValueStore, {
    key: "tufte_dock_column_width",
    property: "--dock-column-width",
  });

  get cardDocked() {
    return (
      this.composerDock.docked ||
      this.chatDock.docked ||
      this.activityDock.docked
    );
  }

  // A topic beside its list is as wide as the cards (topic-split.gjs)
  get columnOpen() {
    return this.cardDocked || this.topicSplit.active;
  }

  get frame() {
    return isAppFrame(getOwner(this));
  }

  @bind
  sidebarMax() {
    return SIDEBAR_MAX;
  }

  @bind
  dockMax() {
    return Math.max(DOCK_MIN, window.innerWidth / 2);
  }

  @bind
  sidebar() {
    return document.querySelector(".sidebar-wrapper");
  }

  @bind
  column() {
    if (this.composerDock.docked) {
      return document.getElementById("reply-control");
    }
    if (this.chatDock.docked) {
      return document.querySelector(".chat-drawer-outlet-container");
    }
    if (this.topicSplit.active && this.topicSplit.swapped) {
      return document.querySelector(".topic-split__list");
    }
    return (
      document.querySelector(".activity-dock") ??
      document.getElementById("main-outlet")
    );
  }

  <template>
    {{#if this.frame}}
      <FrameGutter
        class="--sidebar"
        @label={{i18n (themePrefix "frame_gutter.sidebar")}}
        @max={{this.sidebarMax}}
        @measure={{this.sidebar}}
        @min={{SIDEBAR_MIN}}
        @preference={{this.sidebarWidth}}
        @side="start"
      />

      {{#if this.columnOpen}}
        <FrameGutter
          class="--column"
          @label={{i18n (themePrefix "frame_gutter.column")}}
          @max={{this.dockMax}}
          @measure={{this.column}}
          @min={{DOCK_MIN}}
          @preference={{this.columnWidth}}
          @side="end"
        />
      {{/if}}
    {{/if}}
  </template>
}
