import Component from "@glimmer/component";
import { cancel, scheduleOnce } from "@ember/runloop";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import discourseDebounce from "discourse/lib/debounce";

const DEBOUNCE_DELAY = 10;

/**
 * @component ListNavOffset
 * Adds the list nav bar (`.list-controls`), which the app frame pins to the
 * content card's top, to the header offset, so core's bulk-select header,
 * row selection and toasts land below it. Rendered inside the bar it measures.
 *
 * On category pages the category heading in the same bar scrolls out above
 * the card instead: its height is published for the stylesheet to lift the
 * bar's sticky top by, and only the nav's own height counts.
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
      this.#sync(height);
    };

    measure();
    const observer = new ResizeObserver(() => {
      this.#timer = discourseDebounce(this, measure, DEBOUNCE_DELAY);
    });
    observer.observe(bar);

    return () => {
      observer.disconnect();
      cancel(this.#timer);
      document.documentElement.style.removeProperty("--list-nav-height");
      document.documentElement.style.removeProperty("--list-heading-height");
      this.#sync(0);
    };
  });

  #timer = null;

  // Only while the frame pins the bar; elsewhere it scrolls with the page.
  get active() {
    return this.header.frameInset > 0;
  }

  // This render has read the offset, so the write waits for it to finish.
  #sync(height) {
    scheduleOnce("afterRender", this.header, "setListNavHeight", height);
  }

  <template>
    {{#if this.active}}
      <span hidden {{this.track}}></span>
    {{/if}}
  </template>
}
