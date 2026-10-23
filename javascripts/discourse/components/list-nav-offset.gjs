import Component from "@glimmer/component";
import { cancel, scheduleOnce } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import discourseDebounce from "discourse/lib/debounce";

const DEBOUNCE_DELAY = 10;

/**
 * @component ListNavOffset
 * On list pages inside the app frame the nav bar (`.list-controls`) is
 * pinned to the content card's top edge, so its height belongs in the header
 * offset just like the topic bar's: core's bulk-select header, keyboard row
 * selection and toasts then land below it. Rendered in the bar's own outlet,
 * it measures the bar it sits in.
 *
 * On category pages core puts the category heading (logo, description) in
 * the same block. That is let scroll out above the card's edge rather than
 * pin with the nav: the stylesheet lifts the bar's sticky top by the
 * heading's height, published here, and only the nav's own height counts.
 */
export default class ListNavOffset extends Component {
  @service header;

  track = modifier((element) => {
    const bar = element.closest(".list-controls");
    if (!bar) {
      return;
    }

    const measure = () => {
      const barRect = bar.getBoundingClientRect();
      const nav = bar.querySelector(".navigation-container");
      // Everything between the bar's own top padding and the nav (the
      // category heading and its margins) scrolls out above the edge.
      const headingHeight = nav
        ? Math.max(
            0,
            Math.floor(
              nav.getBoundingClientRect().top -
                barRect.top -
                parseFloat(getComputedStyle(bar).paddingTop)
            )
          )
        : 0;
      const height = Math.floor(barRect.height) - headingHeight;
      document.documentElement.style.setProperty(
        "--list-nav-height",
        `${height}px`
      );
      document.documentElement.style.setProperty(
        "--list-heading-height",
        `${headingHeight}px`
      );
      this.sync(height);
    };

    measure();
    const observer = new ResizeObserver(() => {
      this.timer = discourseDebounce(this, measure, DEBOUNCE_DELAY);
    });
    observer.observe(bar);

    return () => {
      observer.disconnect();
      cancel(this.timer);
      document.documentElement.style.removeProperty("--list-nav-height");
      document.documentElement.style.removeProperty("--list-heading-height");
      this.sync(0);
    };
  });

  // The offset is tracked state this render has read, so the write waits
  // for the render to finish.
  sync(height) {
    scheduleOnce("afterRender", this.header, "setListNavHeight", height);
  }

  // Only while the frame pins the bar; elsewhere it scrolls with the page.
  get active() {
    return this.header.frameInset > 0;
  }

  <template>
    {{#if this.active}}
      <span hidden {{this.track}}></span>
    {{/if}}
  </template>
}
