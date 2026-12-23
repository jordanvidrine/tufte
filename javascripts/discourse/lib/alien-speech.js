// The alien's alphabet: strokes in a cell 10 wide and 14 tall, each the same
// width, joined at right angles and dots as a circuit's traces are
export const GLYPHS = [
  "M2 2h6v5H2v5h6",
  "M5 2v10M2 5h6M8 12h.01",
  "M2 12V2h6v6H5",
  "M2 2l6 5-6 5M8 2h.01",
  "M5 2L2 7l3 5 3-5zM5 7h.01",
  "M2 2v10h6M5 2v6h3",
  "M8 2H2v10h6V7H5",
  "M2 7h6M5 2v2M5 10v2M2 2h.01M8 12h.01",
  "M2 12V7h6V2M2 2h.01M8 12h.01",
  "M2 2h6L2 12h6M5 7h.01",
  "M2 5a3 3 0 0 1 6 0v7M2 9v3",
  "M2 2v4h6V2M5 6v6M2 12h.01M8 12h.01",
  "M8 2L2 7h6l-6 5",
  "M2 2h6v10M2 6v6h3",
];

const SPACE = null;

// Short, as it's shy. By letters of the alphabet above, none of which means
// anything, as far as anyone knows.
const HAILING = [
  [4, 0, 10, SPACE, 7, 2],
  [11, 3, SPACE, 6, 9, 1],
  [5, 12, 8, 4],
  [2, 7, SPACE, 13, 0, 3],
];
const ABOARD = [
  [9, 4, 11],
  [6, 1, 3, SPACE, 10, 5],
  [12, 8, SPACE, 4, 7, 0],
  [13, 2, 9, 6, 4],
];

/**
 * Something for the alien to say.
 *
 * @param {boolean} aboard - Whether alien mode is on.
 * @param {(number | null)[]} [last] - What it said before, not to repeat.
 * @returns {(number | null)[]} Places in GLYPHS, or null for a space.
 */
export function somethingToSay(aboard, last) {
  const phrases = (aboard ? ABOARD : HAILING).filter(
    (phrase) => phrase !== last
  );
  return phrases[Math.floor(Math.random() * phrases.length)];
}
