import { tracked } from "@glimmer/tracking";
import { later } from "@ember/runloop";
import Service, { service } from "@ember/service";

const KEY = "tufte_alien_mode";
const TRAVEL_MS = 1100;

/**
 * An easter egg: the alien at the siderail's foot (alien-button.gjs) turns the
 * site into its ship, and back. The colours are in alien-mode.scss, and the
 * scene behind the cards in alien-scene.gjs. Kept per browser.
 */
export default class AlienMode extends Service {
  @service keyValueStore;
  @service siderail;

  @tracked on = this.keyValueStore.get(KEY) === "true";

  #travelling = false;

  /** Whether it shows: only along with the siderail, which has the way back. */
  get active() {
    return this.on && this.siderail.active;
  }

  /**
   * Turns it on or off, spreading from an element, or shrinking back into it.
   *
   * @param {Element} origin
   */
  async toggle(origin) {
    if (this.#travelling) {
      return;
    }
    if (
      !document.startViewTransition ||
      window.matchMedia("(prefers-reduced-motion: reduce)").matches
    ) {
      this.#flip();
      return;
    }

    const root = document.documentElement;
    const leaving = this.on;
    const { x, y, width, height } = origin.getBoundingClientRect();
    const at = `${x + width / 2}px ${y + height / 2}px`;
    const reach = Math.hypot(window.innerWidth, window.innerHeight);
    const circles = [`circle(0px at ${at})`, `circle(${reach}px at ${at})`];

    this.#travelling = true;
    root.classList.add("alien-travel", leaving ? "--leaving" : "--arriving");
    try {
      const transition = document.startViewTransition(async () => {
        this.#flip();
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
      root.classList.remove("alien-travel", "--leaving", "--arriving");
    }
  }

  #flip() {
    this.on = !this.on;
    this.keyValueStore.set({ key: KEY, value: String(this.on) });
  }
}
