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
 * a docked composer or chat (frame-gutters.scss).
 */
export default class FrameGutters extends Component {
  @service chatDock;
  @service composerDock;
  @service keyValueStore;

  // On the body, as core's own value for it is set there
  sidebarWidth = new WidthPreference(this.keyValueStore, {
    key: "tufte_sidebar_width",
    property: "--d-sidebar-width",
    element: document.body,
  });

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
  replyControl() {
    return document.getElementById("reply-control");
  }

  @bind
  chatDrawer() {
    return document.querySelector(".chat-drawer-outlet-container");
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

      {{#if this.composerDock.docked}}
        <FrameGutter
          class="--composer"
          @label={{i18n (themePrefix "frame_gutter.composer")}}
          @max={{this.dockMax}}
          @measure={{this.replyControl}}
          @min={{DOCK_MIN}}
          @preference={{this.composerDock.preference}}
          @side="end"
        />
      {{/if}}

      {{#if this.chatDock.docked}}
        <FrameGutter
          class="--chat"
          @label={{i18n (themePrefix "frame_gutter.chat")}}
          @max={{this.dockMax}}
          @measure={{this.chatDrawer}}
          @min={{DOCK_MIN}}
          @preference={{this.chatDock.preference}}
          @side="end"
        />
      {{/if}}
    {{/if}}
  </template>
}
