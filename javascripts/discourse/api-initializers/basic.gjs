import { tracked } from "@glimmer/tracking";
import { apiInitializer } from "discourse/lib/api";
import HiddenHeader from "../components/hidden-header";
import ListBreadcrumb from "../components/list-breadcrumb";
import ListNavOffset from "../components/list-nav-offset";
import ListSearchButton from "../components/list-search-button";
import { SEARCH_INPUT_ID } from "../components/search-modal";
import SidebarHeader from "../components/sidebar-header";
import TopicBreadcrumb from "../components/topic-breadcrumb";
import UserPanel from "../components/user-panel";

export default apiInitializer((api) => {
  const site = api.container.lookup("service:site");

  api.modifyClass(
    "service:header",
    (Superclass) =>
      class extends Superclass {
        /** Height of the theme's sticky breadcrumb bar, stacked under the site header. */
        @tracked breadcrumbHeight = 0;

        /**
         * Viewport top to the inside of the content card's top edge while
         * the app frame is on (see app-frame.scss); 0 otherwise.
         */
        @tracked frameInset = 0;

        /** Height of the list nav bar while the app frame pins it; 0 elsewhere. */
        @tracked listNavHeight = 0;

        get topicInfoVisible() {
          return false;
        }

        // Core measures the site header into `headerOffset`, and the
        // post-stream viewport tracker, jump offsets and sticky elements all
        // read it. The breadcrumb bar is sticky directly under the header, so
        // it has to be part of that offset; otherwise the "current post"
        // boundary sits a bar's height too high and every jump reports the
        // post before the one it landed on.
        get headerOffset() {
          return (
            super.headerOffset +
            this.frameInset +
            this.breadcrumbHeight +
            this.listNavHeight
          );
        }

        set headerOffset(value) {
          // Core re-assigns this on every debounced scroll. Skip the write
          // when nothing changed so dependents are not invalidated for no
          // reason.
          if (super.headerOffset !== value) {
            super.headerOffset = value;
          }
          this.syncHeaderOffsetProperty();
        }

        setBreadcrumbHeight(height) {
          if (this.breadcrumbHeight === height) {
            return;
          }
          this.breadcrumbHeight = height;
          this.syncHeaderOffsetProperty();
        }

        setFrameInset(inset) {
          if (this.frameInset === inset) {
            return;
          }
          this.frameInset = inset;
          this.syncHeaderOffsetProperty();
        }

        setListNavHeight(height) {
          if (this.listNavHeight === height) {
            return;
          }
          this.listNavHeight = height;
          this.syncHeaderOffsetProperty();
        }

        // Core writes `--header-offset` right after assigning `headerOffset`,
        // using its own un-augmented number. Re-apply the full value once that
        // synchronous write has happened.
        syncHeaderOffsetProperty() {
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

  // On desktop the horizontal timeline in the breadcrumb bar replaces both the
  // vertical timeline and the topic-progress widget. Returning false here makes
  // core render topic-progress instead of the timeline; the stylesheet hides
  // that and collapses the now-empty right column. Mobile keeps core's
  // behaviour untouched.
  api.registerValueTransformer(
    "topic-navigation-render-timeline",
    ({ value }) => (site.desktopView ? false : value)
  );

  // Rendered inside the posts column rather than `above-main-container`:
  // core hides everything above the post stream (that outlet included)
  // while earlier posts are still unloaded, so a long topic entered part-way
  // through would otherwise have no bar and no timeline until the reader
  // scrolled back to the first post.
  api.renderInOutlet("topic-above-posts", TopicBreadcrumb);

  // The current user at the foot of the sidebar, with the user menu behind
  // it, in place of core's sidebar footer and the header's avatar.
  api.renderInOutlet("after-sidebar-sections", UserPanel);

  // The search field lives in the search modal while it is open, so the
  // search shortcut and core's own header search wiring focus that field.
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

  api.renderInOutlet("before-sidebar-sections", SidebarHeader);

  // The list nav bar's height joins the header offset while the app frame
  // pins the bar (see app-frame.scss).
  api.renderInOutlet("discovery-navigation-bar-above", ListNavOffset);

  // Inside the app frame, lists get the topic bar with the list's path
  // (list-breadcrumb.gjs).
  api.renderInOutlet("discovery-navigation-bar-above", ListBreadcrumb);

  // Search sits by the New topic button on lists (see the component).
  api.renderInOutlet("before-create-topic-button", ListSearchButton);

  // On wide desktop the site header is hidden; this stands in for the parts
  // of it still needed (see the component).
  api.renderInOutlet("below-site-header", HiddenHeader);
});
