import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { registerDestructor } from "@ember/destroyable";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { schedule } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import bodyClass from "discourse/helpers/body-class";
import { bind } from "discourse/lib/decorators";
import optionalService from "discourse/lib/optional-service";
import DButton from "discourse/ui-kit/d-button";
import { isAppFrame } from "../lib/app-frame";
import { watchElement } from "../lib/watch-element";
import SearchButton from "./search-button";

// Routes with a bar of their own (topic, list and chat bars, and live rooms'
// header, which is chat's) or a header (admin) already.
const OWN_BAR_ROUTES = [
  "topic",
  "discovery",
  "tag",
  "tags.intersection",
  "live-room",
  "live-room-invite",
];

const NAMES_KEY = "tufte_page_bar_names";

/**
 * @component PageBar
 * The topic bar (topic-breadcrumb.gjs) for every other page in the app
 * frame: where you are, and search. The path is core's tab title, which
 * names the page and its parents; pages without one take the name of the
 * sidebar link they are on.
 *
 * On pages with core's page header (DPageHeader), the bar takes its title,
 * the stylesheet hides it and the description, and the bar shows its
 * actions, as it does the messages page's new message button. Those are
 * stand-ins that press the page's own buttons: moving the buttons
 * themselves would pull them out from under their page.
 */
export default class PageBar extends Component {
  @service documentTitle;
  @service keyValueStore;
  @service router;
  @service siteSettings;
  @optionalService chatStateManager;

  @tracked headerTitle = null;
  @tracked pageActions = null;
  @tracked parent = null;
  @tracked sidebarName = null;

  watchPageHeader = modifier(() => {
    const outlet = document.getElementById("main-outlet");
    const stopTitle = watchElement(
      outlet,
      () => outlet.querySelector(".d-page-header__title"),
      (title) => (this.headerTitle = title?.textContent.trim() || null)
    );
    const stopActions = watchElement(
      outlet,
      () =>
        outlet.querySelector(".d-page-header__actions") ??
        outlet.querySelector(".user-navigation-secondary .navigation-controls"),
      (actions) => (this.pageActions = actions)
    );
    return () => {
      stopTitle();
      stopActions();
    };
  });

  constructor() {
    super(...arguments);
    this.router.on("routeDidChange", this._readSidebarName);
    registerDestructor(this, () =>
      this.router.off("routeDidChange", this._readSidebarName)
    );
    this._readSidebarName();
  }

  get show() {
    const routeName = this.router.currentRouteName ?? "";
    return (
      isAppFrame(getOwner(this)) &&
      !routeName.startsWith("admin") &&
      !OWN_BAR_ROUTES.some(
        (name) => routeName === name || routeName.startsWith(`${name}.`)
      ) &&
      !this.chatStateManager?.isFullPageActive
    );
  }

  // The search page has its own search field
  get showSearch() {
    return this.router.currentRouteName !== "full-page-search";
  }

  /**
   * Stand-ins for the buttons in the page header's actions, or for the
   * messages page's new message button, which sits in the user navigation.
   */
  get headerActions() {
    const buttons = this.pageActions?.querySelectorAll(
      ".d-page-header__actions .btn, .new-private-message"
    );
    return [...(buttons ?? [])].map((button) => ({
      button,
      icon: [...(button.querySelector(".d-icon")?.classList ?? [])]
        .find((name) => name.startsWith("d-icon-"))
        ?.slice("d-icon-".length),
      label: button.querySelector(".d-button-label")?.textContent.trim(),
      primary: button.classList.contains("btn-primary"),
      title: button.title,
    }));
  }

  /**
   * The page's parents, then the page, as `{ label, href }`. A sidebar link
   * whose path the page's is under leads, so a board is under Boards.
   */
  get segments() {
    const labels = this.#titleSegments;
    // Core's page header names the page more fully than its tab title
    if (this.headerTitle && labels.length) {
      labels[labels.length - 1] = this.headerTitle;
    }
    if (this.parent && labels[0] !== this.parent.label) {
      return [this.parent, ...labels.map((label) => ({ label }))];
    }
    return labels.map((label) => ({ label }));
  }

  get #titleSegments() {
    // Tracked, and set with the full title, which isn't
    if (!this.documentTitle.pageTitle) {
      return this.sidebarName ? [this.sidebarName] : [];
    }

    const parts = (this.documentTitle.getTitle() ?? "").split(" - ");
    const siteIndex = parts.indexOf(this.siteSettings.title);
    return (
      siteIndex === -1
        ? [this.documentTitle.pageTitle]
        : parts.slice(0, siteIndex)
    ).reverse();
  }

  @action
  press(button) {
    button.click();
  }

  // The sidebar marks its active link as it renders the new page. Plugin
  // pages are often linked without being marked, and some swap the sidebar
  // for their own, so the names of links seen before are kept by path.
  @bind
  _readSidebarName() {
    schedule("afterRender", () => {
      if (this.isDestroying || this.isDestroyed) {
        return;
      }

      const names = this.keyValueStore.getObject(NAMES_KEY) ?? {};
      let activeName = null;

      document.querySelectorAll(".sidebar-section-link").forEach((link) => {
        const name = link
          .querySelector(".sidebar-section-link-content-text")
          ?.textContent.trim();
        if (name && link.pathname) {
          names[link.pathname] = name;
          if (link.classList.contains("active")) {
            activeName = name;
          }
        }
      });

      this.keyValueStore.setObject({ key: NAMES_KEY, value: names });

      const path = window.location.pathname;
      const parentPath = Object.keys(names)
        .filter((linkPath) =>
          path.startsWith(`${linkPath.replace(/\/$/, "")}/`)
        )
        .filter((linkPath) => linkPath !== "/" && linkPath !== path)
        .sort((a, b) => b.length - a.length)[0];

      this.sidebarName = activeName ?? names[path] ?? null;
      this.parent = parentPath
        ? { label: names[parentPath], href: parentPath }
        : null;
    });
  }

  <template>
    {{#if this.show}}
      {{bodyClass "has-page-bar"}}
      <span hidden {{this.watchPageHeader}}></span>
      <div class="topic-breadcrumb --page">
        <div class="topic-breadcrumb__container">
          <div class="topic-breadcrumb__path">
            {{#each this.segments as |segment index|}}
              {{#if index}}
                <span class="topic-breadcrumb__separator">/</span>
              {{/if}}
              <span class="topic-breadcrumb__segment">
                {{#if segment.href}}
                  <a
                    class="topic-breadcrumb__link"
                    href={{segment.href}}
                  >{{segment.label}}</a>
                {{else}}
                  {{segment.label}}
                {{/if}}
              </span>
            {{/each}}
          </div>

          <div class="topic-breadcrumb__actions">
            {{#each this.headerActions as |headerAction|}}
              <DButton
                class={{if
                  headerAction.primary
                  "btn-primary topic-breadcrumb__page-action"
                  "btn-default topic-breadcrumb__page-action"
                }}
                @action={{fn this.press headerAction.button}}
                @icon={{headerAction.icon}}
                @translatedLabel={{headerAction.label}}
                @translatedTitle={{headerAction.title}}
              />
            {{/each}}
            {{#if this.showSearch}}
              <SearchButton
                class="btn-transparent topic-breadcrumb__action topic-breadcrumb__search"
              />
            {{/if}}
          </div>
        </div>
      </div>
    {{/if}}
  </template>
}
