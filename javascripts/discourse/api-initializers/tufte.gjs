import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { apiInitializer } from "discourse/lib/api";
import { wantsNewWindow } from "discourse/lib/intercept-click";
import ActivityDock from "../components/activity-dock";
import ChatDock from "../components/chat-dock";
import ChatHeaderSearch from "../components/chat-header-search";
import ChatSidebarButton from "../components/chat-sidebar-button";
import Christmas from "../components/christmas";
import ComposerDock from "../components/composer-dock";
import ComposerDockToggle from "../components/composer-dock-toggle";
import DockAnimation from "../components/dock-animation";
import DockClaims from "../components/dock-claims";
import DockRail from "../components/dock-rail";
import FrameGutters from "../components/frame-gutters";
import Hearth from "../components/hearth";
import HiddenHeader from "../components/hidden-header";
import ListBreadcrumb from "../components/list-breadcrumb";
import ListNavOffset from "../components/list-nav-offset";
import ListSearchButton from "../components/list-search-button";
import PageBar from "../components/page-bar";
import PageClasses from "../components/page-classes";
import { SEARCH_INPUT_ID } from "../components/search-popover";
import SearchShortcut from "../components/search-shortcut";
import SidebarAddSection from "../components/sidebar-add-section";
import SidebarHeader from "../components/sidebar-header";
import Siderail from "../components/siderail";
import TopicBreadcrumb from "../components/topic-breadcrumb";
import TopicListMeta from "../components/topic-list-meta";
import TopicListOp from "../components/topic-list-op";
import TopicSplit from "../components/topic-split";
import TopicTags from "../components/topic-tags";
import UserPanel from "../components/user-panel";

const ROW_CONTROLS = [
  "a",
  "button",
  "input",
  "label",
  "select",
  "textarea",
  "details",
  "summary",
  "[contenteditable]",
  "[role=button]",
  "[role=link]",
  "[tabindex]:not([tabindex='-1'])",
  ".select-kit",
].join(", ");

export default apiInitializer((api) => {
  const site = api.container.lookup("service:site");

  // Before core swaps the docked editor for its saving bar (composer-dock.js)
  api.modifyClass(
    "service:composer",
    (Superclass) =>
      class extends Superclass {
        // Whichever way the save ends: a returned promise, an early return
        // or a throw
        @action
        save() {
          const composerDock = api.container.lookup("service:composer-dock");
          const dockManager = api.container.lookup("service:dock-manager");
          const settle = () => {
            composerDock.releaseSnapshot();
            // Core reopens the composer when a save fails: then what was asked
            // for meanwhile doesn't open later
            if (composerDock.docked) {
              dockManager.cancelPending();
            }
          };

          composerDock.takeSnapshot();
          let saved;
          try {
            saved = super.save(...arguments);
          } catch (error) {
            settle();
            throw error;
          }

          if (typeof saved?.then === "function") {
            saved.then(settle, settle);
          } else {
            settle();
          }
          return saved;
        }
      }
  );

  api.modifyClass(
    "service:header",
    (Superclass) =>
      class extends Superclass {
        /** Height of the topic bar, stacked under the site header. */
        @tracked breadcrumbHeight = 0;

        /**
         * Viewport top to the inside of the content card's top edge while the
         * app frame is on (app-frame.scss); 0 otherwise.
         */
        @tracked frameInset = 0;

        /** Height of the list nav bar while the app frame pins it; 0 elsewhere. */
        @tracked listNavHeight = 0;

        // Jump offsets, sticky elements and the current-post boundary all read
        // this, so it must include the bars stacked under the header.
        get headerOffset() {
          return (
            super.headerOffset +
            this.frameInset +
            this.breadcrumbHeight +
            this.listNavHeight
          );
        }

        // Core re-assigns this on every debounced scroll; skipping unchanged
        // writes keeps dependents from invalidating.
        set headerOffset(value) {
          if (super.headerOffset !== value) {
            super.headerOffset = value;
          }
          this._syncHeaderOffsetProperty();
        }

        // The topic bar shows the title, so core's header never switches to topic info.
        get topicInfoVisible() {
          return false;
        }

        setBreadcrumbHeight(height) {
          if (this.breadcrumbHeight === height) {
            return;
          }
          this.breadcrumbHeight = height;
          this._syncHeaderOffsetProperty();
        }

        setFrameInset(inset) {
          if (this.frameInset === inset) {
            return;
          }
          this.frameInset = inset;
          this._syncHeaderOffsetProperty();
        }

        setListNavHeight(height) {
          if (this.listNavHeight === height) {
            return;
          }
          this.listNavHeight = height;
          this._syncHeaderOffsetProperty();
        }

        // Core writes `--header-offset` from its own number right after
        // assigning `headerOffset`, so the full value is re-applied after it.
        // Not `#`: modifyClass can't carry private members onto core's class.
        _syncHeaderOffsetProperty() {
          queueMicrotask(() => {
            if (this.isDestroying || this.isDestroyed) {
              return;
            }
            document.documentElement.style.setProperty(
              "--header-offset",
              `${this.headerOffset}px`
            );
          });
        }
      }
  );

  // Points core's search wiring at the modal's field while it is open.
  api.modifyClass(
    "service:search",
    (Superclass) =>
      class extends Superclass {
        get currentSearchInputId() {
          if (
            !this.welcomeBannerSearchInViewport &&
            document.getElementById(SEARCH_INPUT_ID)
          ) {
            return SEARCH_INPUT_ID;
          }
          return super.currentSearchInputId;
        }
      }
  );

  // The list bar (list-breadcrumb.gjs) shows a list's path and views, so core
  // leaves its own out under it. Tag intersections have no list bar, and the
  // mobile tab bar carries the views itself.
  const mobileTabBar = api.container.lookup("service:mobile-tab-bar");
  api.registerValueTransformer("navigation-items", ({ value, context }) =>
    context.forListBar || mobileTabBar.enabled ? value : []
  );
  api.modifyClass(
    "component:d-navigation",
    (Superclass) =>
      class extends Superclass {
        get showBreadCrumbs() {
          return !!this.additionalTags && super.showBreadCrumbs;
        }
      }
  );

  // On desktop a topic's original poster leads its title (topic-list-op.gjs)
  // and its reply count follows its tags (topic-list-meta.gjs); the posters,
  // views and activity go
  api.registerValueTransformer("topic-list-columns", ({ value: columns }) => {
    if (site.desktopView) {
      ["posters", "replies", "views", "activity"].forEach((key) =>
        columns.delete(key)
      );
    }
    return columns;
  });

  // The whole row opens its topic, as core's rows do on mobile. Its links and
  // controls keep their own clicks, and selecting its text doesn't navigate.
  // Passed on as a click on the title, so core's link handling applies.
  api.registerBehaviorTransformer(
    "topic-list-item-click",
    ({ context: { event }, next }) => {
      const title = event.target
        .closest(".topic-list-item")
        ?.querySelector("a.raw-topic-link");
      if (
        !title ||
        event.defaultPrevented ||
        event.target.closest(ROW_CONTROLS) ||
        window.getSelection()?.toString()
      ) {
        return next();
      }

      // A synthetic click's modifier keys don't open a new tab. Checked
      // first: core reads a prevented event as wanting one.
      const newTab = event.button === 1 || wantsNewWindow(event);
      event.preventDefault();
      if (newTab) {
        window.open(title.href, "_blank", "noopener,noreferrer");
        return;
      }
      title.dispatchEvent(
        new MouseEvent("click", { bubbles: true, cancelable: true })
      );
    }
  );

  // Marks the topic being read where a list shows it beside the topic
  // (topic-split.gjs)
  const router = api.container.lookup("service:router");
  api.container.lookup("service:topic-split");
  // Early, to hear the first list's URL
  api.container.lookup("service:topics-column");
  api.registerValueTransformer(
    "topic-list-item-class",
    ({ value, context: { topic } }) => {
      const reading = router.currentRoute?.find(
        (route) => route.name === "topic"
      );
      if (reading && Number(reading.params.id) === topic.id) {
        value.push("is-current-topic");
      }
      return value;
    }
  );

  // The topic bar's horizontal timeline replaces core's on desktop. With
  // false core renders topic-progress instead, which the stylesheet hides.
  api.registerValueTransformer(
    "topic-navigation-render-timeline",
    ({ value }) => (site.desktopView ? false : value)
  );

  // No viewport check: core reads the panel during boot, before one is
  // allowed, and without the rail these are the panels chat picks anyway.
  api.registerValueTransformer("sidebar-panel", ({ value }) => {
    if (!api.getCurrentUser()) {
      return value;
    }
    if (api.container.lookup("service:siderail").mode === "chat") {
      return "chat";
    }
    return value === "chat" ? "main" : value;
  });

  // Not `above-main-container`: core hides everything above the post stream
  // while earlier posts are unloaded, which would drop the bar mid-topic.
  api.renderInOutlet("topic-above-posts", TopicBreadcrumb);

  api.renderInOutlet("after-sidebar-sections", SidebarAddSection);
  api.renderInOutlet("after-sidebar-sections", Hearth);
  api.renderInOutlet("after-sidebar-sections", UserPanel);
  api.renderInOutlet("before-sidebar-sections", SidebarHeader);
  api.renderInOutlet("discovery-navigation-bar-above", ListNavOffset);
  api.renderInOutlet("discovery-navigation-bar-above", ListBreadcrumb);
  api.renderInOutlet("before-create-topic-button", ListSearchButton);
  api.renderInOutlet("topic-list-before-link", TopicListOp);
  api.renderInOutlet("topic-list-before-category", TopicListMeta);
  api.renderInOutlet("topic-list-tags-wrapper", TopicTags);
  api.renderInOutlet("bookmark-list-tags-wrapper", TopicTags);
  api.renderInOutlet("below-site-header", HiddenHeader);
  api.renderInOutlet("below-site-header", Christmas);
  api.renderInOutlet("below-site-header", ComposerDock);
  api.renderInOutlet("before-composer-toggles", ComposerDockToggle);
  api.renderInOutlet("below-site-header", ChatDock);
  api.renderInOutlet("below-site-header", ChatHeaderSearch);
  api.renderInOutlet("below-site-header", ChatSidebarButton);
  api.renderInOutlet("below-site-header", DockAnimation);
  api.renderInOutlet("below-site-header", DockClaims);
  api.renderInOutlet("below-site-header", FrameGutters);
  api.renderInOutlet("below-site-header", SearchShortcut);
  api.renderInOutlet("below-site-header", Siderail);
  api.renderInOutlet("below-site-header", ActivityDock);
  api.renderInOutlet("below-site-header", TopicSplit);
  api.renderInOutlet("below-site-header", DockRail);
  api.renderInOutlet("below-site-header", PageClasses);
  api.renderInOutlet("above-main-container", PageBar);
});
