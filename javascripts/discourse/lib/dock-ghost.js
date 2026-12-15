import { schedule } from "@ember/runloop";

// The cards that can be beside the content (app-frame.scss)
const DOCKED = [
  "has-docked-composer",
  "has-docked-chat",
  "has-docked-activity",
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
  if (!copy || reducedMotion()) {
    return;
  }

  // After the render that took the card away, before it's painted
  requestAnimationFrame(() => {
    if (DOCKED.some((name) => document.body.classList.contains(name))) {
      return;
    }
    document.body.append(ghostOf(copy, widthProperty));
  });
}

/**
 * As `slideOut`, for a card the coming render replaces: shown at once, so it
 * never goes missing, and held still until the render is done, which can
 * take longer than the slide.
 *
 * @param {HTMLElement | null} copy - The card as it last looked, detached.
 * @param {string} widthProperty - The custom property for the card's width.
 */
export function slideOutAfterRender(copy, widthProperty) {
  if (!copy || reducedMotion()) {
    return;
  }

  const ghost = ghostOf(copy, widthProperty);
  ghost.classList.add("--held");
  document.body.append(ghost);
  schedule("afterRender", () => {
    requestAnimationFrame(() => {
      requestAnimationFrame(() => ghost.classList.remove("--held"));
    });
  });
}

function reducedMotion() {
  return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
}

function ghostOf(copy, widthProperty) {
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
  setTimeout(remove, 2000);
  return ghost;
}

/**
 * Keeps a copy of a card core owns, taken as each click or key that might
 * close it lands: by the time the card is gone, core has emptied it.
 *
 * @param {() => HTMLElement | null} find - Looks up the card.
 * @param {object} [options]
 * @param {string} [options.quiet] - Where in the card a click can't close
 *   it, so it isn't copied for one: where people write and read.
 * @param {{ scroller: string, list: string }} [options.messages] - A long
 *   scrolled list, of which only what's in view is copied.
 * @returns {{ take: () => HTMLElement | null, stop: () => void }}
 */
export function watchCard(find, { quiet, messages } = {}) {
  if (reducedMotion()) {
    return { take: () => null, stop() {} };
  }

  let copy = null;
  const update = () => {
    const card = find();
    if (card) {
      copy = messages ? copyInView(card, messages) : card.cloneNode(true);
    }
  };
  const onPointer = (event) => {
    if (!quiet || !event.target.closest?.(quiet)) {
      update();
    }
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
  document.addEventListener("pointerdown", onPointer, true);
  document.addEventListener("keydown", onKey, true);

  return {
    take: () => copy,
    stop() {
      document.removeEventListener("pointerdown", onPointer, true);
      document.removeEventListener("keydown", onKey, true);
    },
  };
}

function copyInView(card, { scroller, list }) {
  const view = card.querySelector(scroller)?.getBoundingClientRect();
  const items = card.querySelector(list);
  if (!view || !items) {
    return card.cloneNode(true);
  }

  return copyAround(card, items, (item) => {
    const rect = item.getBoundingClientRect();
    return rect.bottom > view.top && rect.top < view.bottom;
  });
}

// The node copied whole, except the list's items, of which only those kept
function copyAround(node, list, keep) {
  if (node === list) {
    const copy = node.cloneNode(false);
    for (const item of node.children) {
      if (keep(item)) {
        copy.append(item.cloneNode(true));
      }
    }
    return copy;
  }

  if (!node.contains(list)) {
    return node.cloneNode(true);
  }

  const copy = node.cloneNode(false);
  for (const child of node.childNodes) {
    copy.append(copyAround(child, list, keep));
  }
  return copy;
}
