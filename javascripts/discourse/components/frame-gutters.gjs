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

  // One width for whichever card is beside the content, as far as the
  // window has room for it (dock.scss)
  columnWidth = new WidthPreference(this.keyValueStore, {
    key: "tufte_dock_column_width",
    property: "--dock-column-preferred",
  });

  // Each card's measure: a new one when the card changes, as the handle
  // finds its box only then
  #activity = () => document.querySelector(".activity-dock");
  #chat = () => document.querySelector(".chat-drawer-outlet-container");
  #composer = () => document.getElementById("reply-control");
  #topic = () => document.getElementById("main-outlet");

  get cardDocked() {
    return (
      this.composerDock.docked ||
      this.chatDock.docked ||
      this.activityDock.docked
    );
  }

  // The list beside a topic renders after the handle, so it's passed itself
  // once it's there
  get column() {
    if (this.composerDock.docked) {
      return this.#composer;
    }
    if (this.chatDock.docked) {
      return this.#chat;
    }
    if (this.activityDock.docked) {
      return this.#activity;
    }
    if (this.topicSplit.active && this.topicSplit.swapped) {
      return this.topicSplit.listElement;
    }
    return this.#topic;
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
