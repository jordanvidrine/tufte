import {
  drawSprite,
  LOG,
  MUSIC_NOTE,
  RADIO,
  RADIO_BEAT,
  RADIO_ON,
  STOCKINGS,
} from "./pixel-sprites";

// Screen pixels to one of the drawing's
const PIXEL = 3;
const ROWS = 50;

const OPENING_TOP = 14;
const FLOOR = 41;

// At most, for each row it rises
const COOLING = 0.08;
const FLAMES = [
  [0.93, "#fff4cf"],
  [0.78, "#ffdf73"],
  [0.6, "#fbb02d"],
  [0.44, "#f27d1a"],
  [0.29, "#d9481a"],
  [0.17, "#a32718"],
  [0.09, "#5e1513"],
];
const BRICKS = ["#8d3b2c", "#9c4532", "#7d3226", "#94402f"];
const MORTAR = "#59261f";
const BULBS = ["#ff5148", "#ffd15c", "#5cc8ff", "#7be07b"];

// The same every time it's drawn, unlike Math.random
function grain(x, y) {
  const n = Math.sin(x * 127.1 + y * 311.7) * 43758.5453;
  return n - Math.floor(n);
}

/**
 * Christmas mode's fireplace (hearth.gjs), a few screen pixels to one of its
 * own: a brick hearth with a garland and stockings on its mantel, a radio on
 * the floor beside it, and a fire. The fire is the old demo one: each point takes the heat of one just under it, a little cooler.
 */
export default class HearthScene {
  /** Whether the radio is on. */
  playing = false;

  #canvas;
  #ink;
  #width = 0;
  #wall = document.createElement("canvas");
  #heat = new Float32Array(0);
  #sparks = [];

  constructor(canvas) {
    this.#canvas = canvas;
    this.#ink = canvas.getContext("2d");
  }

  get #left() {
    return Math.min(22, Math.max(11, Math.round(this.#width * 0.19)));
  }

  // Wider, for the radio in front of it
  get #right() {
    return Math.max(this.#left, RADIO[0].length - 1);
  }

  get #opening() {
    return this.#width - this.#left - this.#right;
  }

  get #middle() {
    return this.#left + Math.round(this.#opening / 2);
  }

  // On the stone floor, a little in front of the opening
  get #radioPlace() {
    return {
      x: this.#width - this.#right - 5,
      y: ROWS - 2 - RADIO.length,
    };
  }

  get #fireRows() {
    return FLOOR - 3 - OPENING_TOP;
  }

  /** @param {number} pixels - The screen's. */
  resize(pixels) {
    const width = Math.max(40, Math.ceil(pixels / PIXEL));
    if (width === this.#width) {
      return;
    }
    this.#width = width;
    for (const canvas of [this.#canvas, this.#wall]) {
      canvas.width = width;
      canvas.height = ROWS;
    }
    this.#canvas.style.width = `${width * PIXEL}px`;
    this.#canvas.style.height = `${ROWS * PIXEL}px`;
    this.#heat = new Float32Array(this.#opening * this.#fireRows);
    this.#buildWall();
  }

  /** Where the radio is, in the screen's pixels. */
  get radio() {
    const { x, y } = this.#radioPlace;
    return {
      left: x * PIXEL,
      top: y * PIXEL,
      width: RADIO[0].length * PIXEL,
      height: RADIO.length * PIXEL,
    };
  }

  /** Throws up a few sparks, as when the wood pops. */
  pop() {
    const middle = this.#middle;
    for (let i = 0; i < 3; i++) {
      this.#sparks.push({
        x: middle + (Math.random() - 0.5) * this.#opening * 0.4,
        y: FLOOR - 7,
        across: (Math.random() - 0.5) * 14,
        up: 14 + Math.random() * 16,
        left: 0.6 + Math.random() * 0.9,
      });
    }
  }

  /**
   * @param {number} elapsed - Seconds since the last.
   * @param {number} now - In seconds.
   */
  draw(elapsed, now) {
    if (!this.#width) {
      return;
    }
    const light =
      0.85 + 0.1 * Math.sin(now * 9) + 0.08 * Math.sin(now * 23 + 1);

    this.#burn(now);
    this.#drawFirebox(light);
    this.#drawLogs(now, true);
    this.#drawFlames();
    this.#drawLogs(now, false);
    this.#moveSparks(elapsed);
    this.#drawWall(light);
    this.#drawBulbs(now);
    this.#drawRadio(now);
  }

  #burn(now) {
    const width = this.#opening;
    const rows = this.#fireRows;
    const heat = this.#heat;

    for (let y = 0; y < rows - 1; y++) {
      for (let x = 0; x < width; x++) {
        const from = x + Math.floor(Math.random() * 3) - 1;
        const under =
          from < 0 || from >= width ? 0 : heat[(y + 1) * width + from];
        heat[y * width + x] = Math.max(0, under - Math.random() * COOLING);
      }
    }

    const half = Math.min(width * 0.42, 24);
    for (let x = 0; x < width; x++) {
      const out = Math.abs(x - width / 2) / half;
      const tongues =
        0.82 +
        0.18 * Math.sin(x * 0.55 + now * 4) * Math.sin(now * 2.6 - x / 5);
      heat[(rows - 1) * width + x] =
        out < 1 ? 1.05 * (1 - 0.6 * out * out) * tongues : 0;
    }
  }

  #drawFirebox(light) {
    const ink = this.#ink;
    ink.fillStyle = "#140907";
    ink.fillRect(0, 0, this.#width, ROWS);

    // Its back wall, lit in steps from the fire out
    const middle = this.#middle;
    for (let step = 0; step < 4; step++) {
      const half = Math.round(this.#opening * (0.5 - step * 0.1));
      const top = OPENING_TOP + step * 4;
      ink.fillStyle = `rgb(196 74 24 / ${(light * 10).toFixed(1)}%)`;
      ink.fillRect(middle - half, top, half * 2, FLOOR - top);
    }
  }

  #drawLogs(now, behind) {
    const ink = this.#ink;
    const middle = this.#middle;
    // Closer in a narrow sidebar
    const apart = Math.min(19, Math.floor(this.#opening / 2) - 1);
    const places = behind
      ? [[middle - 9, FLOOR - 9]]
      : [
          [middle - apart, FLOOR - 5],
          [middle + apart - LOG[0].length, FLOOR - 5],
        ];

    for (const [x, y] of places) {
      drawSprite(ink, LOG, x, y);
      // Embers along it
      for (let i = 1; i < 14; i++) {
        const glow = Math.sin(now * (1 + grain(i, x)) + grain(x, i) * 9);
        if (grain(i, y + x) > 0.45 && glow > -0.2) {
          ink.fillStyle = glow > 0.6 ? "#ffb13d" : "#d9481a";
          ink.fillRect(x + i, y + 1 + Math.floor(grain(i, 3) * 3), 1, 1);
        }
      }
    }
  }

  #drawFlames() {
    const ink = this.#ink;
    const width = this.#opening;
    this.#heat.forEach((heat, index) => {
      const color = FLAMES.find(([least]) => heat >= least)?.[1];
      if (color) {
        ink.fillStyle = color;
        ink.fillRect(
          this.#left + (index % width),
          OPENING_TOP + Math.floor(index / width),
          1,
          1
        );
      }
    });
  }

  #moveSparks(elapsed) {
    const ink = this.#ink;
    this.#sparks = this.#sparks.filter((spark) => {
      spark.left -= elapsed;
      spark.x += spark.across * elapsed;
      spark.y -= spark.up * elapsed;
      ink.fillStyle = spark.left > 0.4 ? "#ffd98a" : "#e0591c";
      ink.fillRect(Math.round(spark.x), Math.round(spark.y), 1, 1);
      return spark.left > 0 && spark.y > OPENING_TOP;
    });
  }

  #drawWall(light) {
    const ink = this.#ink;
    ink.drawImage(this.#wall, 0, 0);

    // The fire's light on the bricks either side
    const from = OPENING_TOP - 3;
    const right = this.#left + this.#opening;
    for (const reach of [3, 6, 10]) {
      ink.fillStyle = `rgb(255 150 50 / ${(light * 9).toFixed(1)}%)`;
      ink.fillRect(this.#left - reach, from, reach, FLOOR - from);
      ink.fillRect(right, from, reach, FLOOR - from);
    }
    ink.fillRect(this.#left - 6, FLOOR, this.#opening + 12, 2);
  }

  #drawBulbs(now) {
    const ink = this.#ink;
    for (let x = 3, i = 0; x < this.#width - 1; x += 6, i++) {
      const color = BULBS[i % BULBS.length];
      const y = this.#garland(x) + 2;
      const lit = Math.sin(now * 1.6 + i * 1.9) > -0.55;
      ink.globalAlpha = lit ? 0.3 : 0;
      ink.fillStyle = color;
      ink.fillRect(x - 1, y - 1, 4, 4);
      ink.globalAlpha = lit ? 1 : 0.45;
      ink.fillRect(x, y, 2, 2);
      ink.globalAlpha = 1;
    }
  }

  // On, its dial is lit, its speaker beats, and notes come off the top
  #drawRadio(now) {
    const ink = this.#ink;
    const { x, y } = this.#radioPlace;
    if (!this.playing) {
      drawSprite(ink, RADIO, x, y);
      return;
    }

    const beat = Math.sin(now * 5) > 0.2;
    drawSprite(ink, RADIO, x, y, beat ? RADIO_BEAT : RADIO_ON);
    for (const turn of [0, 0.5]) {
      const part = (now * 0.4 + turn) % 1;
      const sway = Math.round(1.5 * Math.sin(part * 9 + turn * 6));
      ink.globalAlpha = Math.min(1, 4 * part, 3 * (1 - part));
      drawSprite(
        ink,
        MUSIC_NOTE,
        x + (turn ? 10 : 1) + sway,
        y + 4 - Math.round(part * 9)
      );
      ink.globalAlpha = 1;
    }
  }

  // How far down it hangs, in loops
  #garland(x) {
    return 4 + Math.round(3 * Math.abs(Math.sin((x * Math.PI) / 20)));
  }

  // All that stays put: the bricks round an arched opening, the mantel over
  // them and the stone under
  #buildWall() {
    const ink = this.#wall.getContext("2d");
    const width = this.#width;
    const put = (color, x, y, w = 1, h = 1) => {
      ink.fillStyle = color;
      ink.fillRect(x, y, w, h);
    };

    put(MORTAR, 0, 0, width, FLOOR);
    for (let y = 4, row = 0; y < FLOOR; y += 4, row++) {
      for (let x = row % 2 ? -5 : 0; x < width; x += 9) {
        const shade = BRICKS[Math.floor(grain(x, row) * BRICKS.length)];
        put(shade, x, y, 8, 3);
        put("rgb(255 220 180 / 12%)", x, y, 8, 1);
      }
    }

    const right = this.#left + this.#opening;
    ink.clearRect(this.#left, OPENING_TOP, this.#opening, FLOOR - OPENING_TOP);
    for (const [inset, y] of [
      [3, 0],
      [1, 1],
      [1, 2],
    ]) {
      put(MORTAR, this.#left, OPENING_TOP + y, inset);
      put(MORTAR, right - inset, OPENING_TOP + y, inset);
    }

    put("#b8b0a4", 0, FLOOR, width, 1);
    put("#8e857a", 0, FLOOR + 1, width, ROWS - FLOOR - 1);
    // Two rows of slabs, the nearer ones larger
    const joint = "#6f675e";
    put("#9c9388", 0, FLOOR + 1, width, 3);
    put(joint, 0, FLOOR + 4, width, 1);
    for (let x = 9; x < width; x += 17) {
      put(joint, x, FLOOR + 1, 1, 3);
    }
    for (let x = 2; x < width; x += 23) {
      put(joint, x, FLOOR + 5, 1, ROWS - FLOOR - 5);
    }

    put("#a9693a", 0, 0, width, 1);
    put("#7d4825", 0, 1, width, 2);
    put("#4d2a16", 0, 3, width, 1);

    for (let x = 0; x < width; x++) {
      const y = this.#garland(x);
      for (let down = -1; down < 3; down++) {
        const green = ["#2f7d4b", "#24643b", "#184a2b"];
        const leaf = grain(x, down);
        if (down < 2 || leaf > 0.45) {
          put(green[Math.floor(leaf * 3)], x, y + down);
        }
      }
    }

    const half = Math.round(this.#left / 2) - 4;
    drawSprite(ink, STOCKINGS[0], half, 12);
    drawSprite(ink, STOCKINGS[1], width - Math.round(this.#right / 2) - 4, 12);
  }
}
