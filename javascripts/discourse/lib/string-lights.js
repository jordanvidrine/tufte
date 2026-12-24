import { runFrames } from "./run-frames";

const PIXEL = 3;
const SPACING = 13;

const BULBS = [
  { lit: "#f5372f", shine: "#ff9d92", dim: "#a33a35" },
  { lit: "#26a653", shine: "#8fe6a8", dim: "#2f7449" },
  { lit: "#ffb81f", shine: "#ffe79a", dim: "#a88338" },
  { lit: "#2f8df0", shine: "#a5d3ff", dim: "#3c668f" },
  { lit: "#ff7a1a", shine: "#ffc596", dim: "#a5622f" },
];
const WIRE = "#1f5a35";

/**
 * Christmas mode's string lights (christmas.gjs): pixelated bulbs across the
 * content card's top corner, hung from behind its edges. They twinkle and
 * sway a little, unless they're to keep still.
 */
export default class StringLights {
  #canvas;
  #ink;
  #still;
  #stopFrames = null;

  constructor(canvas, { still = false } = {}) {
    this.#canvas = canvas;
    this.#ink = canvas.getContext("2d");
    this.#still = still;
  }

  start() {
    // At once, to be up as the look arrives
    this.#draw(0);
    this.#stopFrames = runFrames(this.#still ? 2 : 12, (elapsed, now) =>
      this.#draw(now)
    );
  }

  stop() {
    this.#stopFrames?.();
  }

  // Over the part of the content card in view, inside its border. Followed
  // each frame, as the columns beside it come and go.
  #fit() {
    const outlet = document.getElementById("main-outlet");
    if (!outlet) {
      return false;
    }
    const { left, width } = outlet.getBoundingClientRect();
    const canvas = this.#canvas;
    canvas.style.left = `${left + 1}px`;
    canvas.style.width = `${width - 2}px`;
    // Which clears it too
    canvas.width = Math.round((width - 2) / PIXEL);
    canvas.height = Math.round(canvas.clientHeight / PIXEL);
    return true;
  }

  #draw(now) {
    if (!this.#fit()) {
      return;
    }
    const points = this.#hang(this.#still ? 0 : Math.sin(now * 0.9) * 0.9);

    this.#ink.fillStyle = WIRE;
    for (const [x, y] of points) {
      this.#ink.fillRect(Math.round(x), Math.round(y), 1, 1);
    }
    for (let at = 4, i = 0; at < points.length; at += SPACING, i++) {
      const lit = this.#still || Math.sin(now * 2.2 + i * 2.4) > -0.5;
      this.#bulb(points[at], BULBS[i % BULBS.length], lit);
    }
  }

  // A point for about each pixel along the string, from past the card's top
  // edge to past its side. It reaches less far across a narrow card.
  #hang(sway) {
    const { width } = this.#canvas;
    const reach = Math.min(96, width * 0.36);
    const sag = reach * 0.14 + sway;
    const [fromX, fromY] = [width - reach, -3];
    const [toX, toY] = [width + 2, reach * 0.66];
    const count = Math.round(Math.hypot(toX - fromX, toY - fromY) * 1.06);
    return Array.from({ length: count }, (_, step) => {
      const part = step / count;
      return [
        fromX + (toX - fromX) * part,
        fromY + (toY - fromY) * part + 4 * sag * part * (1 - part),
      ];
    });
  }

  #bulb([pointX, pointY], { lit: bright, shine, dim }, lit) {
    const ink = this.#ink;
    const x = Math.round(pointX);
    const y = Math.round(pointY);
    const put = (color, left, top, width, height) => {
      ink.fillStyle = color;
      ink.fillRect(x + left, y + top, width, height);
    };

    if (lit) {
      ink.globalAlpha = 0.15;
      put(bright, -4, 2, 9, 7);
      put(bright, -3, 1, 7, 9);
      ink.globalAlpha = 1;
    }
    // A cap, and a bulb that narrows to its tip
    const color = lit ? bright : dim;
    put("#2c6b42", -1, 1, 3, 1);
    put(color, -1, 2, 3, 6);
    put(color, -2, 3, 5, 3);
    put(color, 0, 8, 1, 1);
    if (lit) {
      put(shine, -1, 3, 1, 2);
    }
  }
}
