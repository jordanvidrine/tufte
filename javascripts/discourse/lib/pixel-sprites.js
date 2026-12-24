// Christmas mode's drawings, a letter to a pixel and a dot for none
const COLORS = {
  d: "#3a2014", // bark, its shadow
  b: "#6b3e23",
  B: "#8a5530",
  l: "#e0b077", // cut wood
  r: "#b97f48", // its rings
  c: "#fff3dc", // wool
  R: "#c22b31",
  S: "#8f1b23",
  G: "#2f7d4b",
  H: "#1e5a35",
  y: "#f2cf7a", // gilt
  g: "#c4924f",
  v: "#6e4d2a",
  w: "#cb935a", // timber
  W: "#80502c",
  q: "#a26c3c",
  x: "#6a4226",
  e: "rgb(20 8 5 / 60%)", // an outline
  K: "#231a15", // the radio's case, handle, dial and aerial
  D: "#101d20",
  t: "#8db5a4",
  n: "#ea5a3c",
  s: "#d6d1c4",
  m: "#cf9a35",
};

export const LOG = [
  ".ddddddddddddddd..",
  "dbbbbbbbBbbbbbdll.",
  "dbBbbbbbbbbbBbdlrl",
  "dbbbbBbbbbbbbbdll.",
  ".ddddddddddddddd..",
];

const STOCKING = [
  "cccccc..",
  "cccccc..",
  ".RRRR...",
  ".RRRR...",
  ".RRRR...",
  ".RRRRR..",
  ".SRRRRR.",
  ".SSRRRcc",
  "..SSRRc.",
];

const GREEN_STOCKING = STOCKING.map((row) =>
  row.replaceAll("R", "G").replaceAll("S", "H")
);

export const STOCKINGS = [STOCKING, GREEN_STOCKING];

export const MUSIC_NOTE = ["..mm", "..m.", "..m.", "mmm.", "mm.."];

// As it's seen face on
const RADIO_FRONT = [
  "qqqqqqqqqqqqqqqq",
  "qKKyyyKKyyyyyyyq",
  "qKyvyvyKgDDDDDgq",
  "qyvyvyvygtDtDtgq",
  "qyyvKvyygtDnDtgq",
  "qyvyvyvygDDnDDgq",
  "qKyvyvyKyyyyyyyq",
  "qKKyyyKKgKgKgKgq",
  "qKKKKKKKgggggggq",
  "WWWWWWWWWWWWWWWW",
];

/**
 * The radio as a box, turned a little to one side and seen from a little
 * above: its front, with its side and its top going back from it.
 *
 * @returns {string[]}
 */
function buildRadio() {
  const front = RADIO_FRONT[0].length;
  const tall = RADIO_FRONT.length;
  const depth = 3;
  // It comes nearer once, between the speaker and the dial, to keep both whole
  const near = (x) => (x > 7 ? 1 : 0);
  const rise = (back) => Math.ceil(back * 0.6);
  // Room round it for its outline, and over it for its aerial
  const left = 1;
  const top = 9;
  const grid = Array.from({ length: top + tall + 2 }, () =>
    Array(front + depth + 2).fill(".")
  );
  const put = (x, y, letter) => (grid[top + y][left + x] = letter);

  for (let back = depth; back > 0; back--) {
    for (let x = 0; x < front; x++) {
      put(x + back, near(x) - rise(back), "w");
      put(x + back, near(x) - rise(back) + 1, "w");
    }
    for (let y = 0; y < tall; y++) {
      put(front - 1 + back, 1 - rise(back) + y, "x");
    }
  }
  for (let x = 0; x < front; x++) {
    RADIO_FRONT.forEach((row, y) => put(x, near(x) + y, row[x]));
  }

  // The handle, along the middle of its top, and the aerial at its far corner
  for (let x = 4; x < 13; x++) {
    put(x, -4, "K");
  }
  for (const x of [4, 12]) {
    for (let y = -3; y < 0; y++) {
      put(x, y, "K");
    }
  }
  for (let y = -1; y > -9; y--) {
    put(y > -5 ? 16 : 17, y, y === -8 ? "K" : "s");
  }

  // Outlined, to stand out from the bricks
  const drawn = grid.map((row) => row.map((letter) => !".Ks".includes(letter)));
  grid.forEach((row, y) =>
    row.forEach((letter, x) => {
      const beside =
        drawn[y][x - 1] ||
        drawn[y][x + 1] ||
        drawn[y - 1]?.[x] ||
        drawn[y + 1]?.[x];
      if (letter === "." && beside) {
        row[x] = "e";
      }
    })
  );
  return grid.map((row) => row.join(""));
}

export const RADIO = buildRadio();

// Its dial lit
export const RADIO_ON = { D: "#75602c", t: "#fff0b8" };
// And its speaker, on the beat
export const RADIO_BEAT = { ...RADIO_ON, y: "#ffe9a6", v: "#a87a44" };

/**
 * Draws one, a canvas pixel to a pixel.
 *
 * @param {CanvasRenderingContext2D} ink
 * @param {string[]} sprite
 * @param {number} x
 * @param {number} y
 * @param {Record<string, string>} [colors] - In place of its own.
 */
export function drawSprite(ink, sprite, x, y, colors) {
  sprite.forEach((row, down) => {
    [...row].forEach((letter, along) => {
      if (letter === ".") {
        return;
      }
      ink.fillStyle = colors?.[letter] ?? COLORS[letter];
      ink.fillRect(Math.round(x) + along, Math.round(y) + down, 1, 1);
    });
  });
}
