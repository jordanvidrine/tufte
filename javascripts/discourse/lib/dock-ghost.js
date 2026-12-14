// The cards that can be beside the content (app-frame.scss)
const DOCKED = [
  "has-docked-composer",
  "has-docked-chat",
  "has-docked-notifications",
  "has-docked-topics",
];

/**
 * Slides a copy of a card that just left the column back out under the dock
 * rail, as the content eases over, instead of it vanishing (dock-rail.scss).
 * Not when another card takes its place, which slides in itself.
 *
 * @param {HTMLElement | null} copy - The card as it last looked, detached.
 * @param {string} widthProperty - The custom property for the card's width.
 */
export function slideOut(copy, widthProperty) {
  if (!copy || window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
    return;
  }

  // After the render that took the card away, before it's painted
  requestAnimationFrame(() => {
    if (DOCKED.some((name) => document.body.classList.contains(name))) {
      return;
    }

    copy.removeAttribute("style");
    copy.querySelectorAll("[id]:not(#reply-control)").forEach((element) => {
      element.removeAttribute("id");
    });

    const ghost = document.createElement("div");
    ghost.className = "dock-ghost";
    ghost.inert = true;
    ghost.setAttribute("aria-hidden", "true");
    ghost.style.setProperty("--dock-ghost-width", `var(${widthProperty})`);
    ghost.append(copy);

    const remove = () => ghost.remove();
    ghost.addEventListener("animationend", remove, { once: true });
    setTimeout(remove, 1000);
    document.body.append(ghost);
  });
}

/**
 * Keeps a copy of a card core owns, taken as each click or key that might
 * close it lands: by the time the card is gone, core has emptied it.
 *
 * @param {() => HTMLElement | null} find - Looks up the card.
 * @returns {{ take: () => HTMLElement | null, stop: () => void }}
 */
export function watchCard(find) {
  let copy = null;
  const update = () => {
    copy = find()?.cloneNode(true) ?? copy;
  };
  const onKey = (event) => {
    if (
      event.key === "Escape" ||
      (event.key === "Enter" && (event.metaKey || event.ctrlKey))
    ) {
      update();
    }
  };

  update();
  document.addEventListener("pointerdown", update, true);
  document.addEventListener("keydown", onKey, true);

  return {
    take: () => copy,
    stop() {
      document.removeEventListener("pointerdown", update, true);
      document.removeEventListener("keydown", onKey, true);
    },
  };
}
