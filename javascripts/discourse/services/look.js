import { tracked } from "@glimmer/tracking";
import { later } from "@ember/runloop";
import Service, { service } from "@ember/service";

const KEY = "tufte_look";
const TRAVEL_MS = 1100;

/**
 * The look the site wears over its own, put on from the siderail's foot:
 * Christmas (christmas.gjs), or none. Kept per browser.
 */
export default class Look extends Service {
  @service keyValueStore;
  @service siderail;

  /** @type {"christmas" | null} */
  @tracked current = this.keyValueStore.get(KEY) || null;

  #travelling = false;

  /** The one that shows: only along with the siderail, which has the way back. */
  get active() {
    return this.siderail.active ? this.current : null;
  }

  /**
   * Puts a look on, spreading from an element, or takes it off, shrinking back
   * into it.
   *
   * @param {"christmas"} name
   * @param {Element} origin
   */
  async toggle(name, origin) {
    if (this.#travelling) {
      return;
    }
    const leaving = this.current === name;
    const next = leaving ? null : name;
    if (
      !document.startViewTransition ||
      window.matchMedia("(prefers-reduced-motion: reduce)").matches
    ) {
      this.#wear(next);
      return;
    }

    const root = document.documentElement;
    const { x, y, width, height } = origin.getBoundingClientRect();
    const at = `${x + width / 2}px ${y + height / 2}px`;
    const reach = Math.hypot(window.innerWidth, window.innerHeight);
    const circles = [`circle(0px at ${at})`, `circle(${reach}px at ${at})`];

    this.#travelling = true;
    root.classList.add("look-travel", leaving ? "--leaving" : "--arriving");
    try {
      const transition = document.startViewTransition(async () => {
        this.#wear(next);
        // The scene renders and draws its first frame. Not an animation
        // frame: none come while the page is held for the transition.
        await new Promise((resolve) => later(resolve, 60));
      });
      await transition.ready;
      root.animate(
        { clipPath: leaving ? circles.reverse() : circles },
        {
          duration: TRAVEL_MS,
          easing: "cubic-bezier(0.7, 0, 0.2, 1)",
          fill: "both",
          pseudoElement: `::view-transition-${leaving ? "old" : "new"}(root)`,
        }
      );
      await transition.finished;
    } catch {
      // Skipped, as when the tab is hidden: the mode has changed all the same
    } finally {
      this.#travelling = false;
      root.classList.remove("look-travel", "--leaving", "--arriving");
    }
  }

  #wear(name) {
    this.current = name;
    this.keyValueStore.set({ key: KEY, value: name ?? "" });
  }
}
