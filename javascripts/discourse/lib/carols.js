// Carols old enough to be anyone's, as notes and how many beats each lasts,
// and a chord for each bar of three
const SILENT_NIGHT = {
  beat: 0.62,
  pickup: 0,
  transpose: -2,
  melody:
    "G4 1.5 A4 .5 G4 1 E4 3 G4 1.5 A4 .5 G4 1 E4 3 " +
    "D5 2 D5 1 B4 3 C5 2 C5 1 G4 3 " +
    "A4 2 A4 1 C5 1.5 B4 .5 A4 1 G4 1.5 A4 .5 G4 1 E4 3 " +
    "A4 2 A4 1 C5 1.5 B4 .5 A4 1 G4 1.5 A4 .5 G4 1 E4 3 " +
    "D5 2 D5 1 F5 1.5 D5 .5 B4 1 C5 3 E5 3 " +
    "C5 1 G4 1 E4 1 G4 1.5 F4 .5 D4 1 C4 6",
  chords: "C C C C G7 G7 C C F F C C F F C C G7 G7 C C C G7 C C",
};

const VERSE =
  "C4 .5 F4 .75 F4 .25 F4 1.5 G4 .5 A4 .75 A4 .25 A4 1.5 A4 .5 " +
  "G4 .5 A4 .5 Bb4 1 E4 1 G4 1 F4 1 - .5 ";
const O_CHRISTMAS_TREE = {
  beat: 0.66,
  pickup: 0.5,
  transpose: 0,
  melody:
    VERSE +
    VERSE +
    "C5 .5 C5 .75 A4 .25 D5 1.5 C5 .5 C5 .5 Bb4 .5 Bb4 1.5 Bb4 .5 " +
    "Bb4 .75 G4 .25 C5 1.5 Bb4 .5 Bb4 .5 A4 .5 A4 1 - .5 " +
    VERSE,
  chords: "F F C7 F F F C7 F F C7 C7 F F F C7 F",
};

const STEPS = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const CHORDS = {
  C: [48, 52, 55],
  F: [53, 57, 60],
  G7: [55, 59, 65],
  C7: [48, 52, 58],
};

function frequency(key) {
  return 440 * 2 ** ((key - 69) / 12);
}

function toKey(name) {
  const [, letter, flat, octave] = name.match(/^([A-G])(b?)(\d)$/);
  return 12 * (Number(octave) + 1) + STEPS[letter] - (flat ? 1 : 0);
}

/**
 * @typedef {Object} Carol
 * @property {number} length - In seconds.
 * @property {{ at: number, length: number, pitch: number }[]} notes
 * @property {{ at: number, length: number, pitches: number[] }[]} bars
 */

/** @returns {Carol} */
function read({ beat, pickup, transpose, melody, chords }) {
  const notes = [];
  const parts = melody.trim().split(/\s+/);
  let at = 0;
  for (let i = 0; i < parts.length; i += 2) {
    const length = Number(parts[i + 1]) * beat;
    if (parts[i] !== "-") {
      const pitch = frequency(toKey(parts[i]) + transpose);
      notes.push({ at, length, pitch });
    }
    at += length;
  }

  const bars = chords.split(" ").map((name, index) => ({
    at: (pickup + index * 3) * beat,
    length: 3 * beat,
    pitches: CHORDS[name].map((key) => frequency(key + transpose)),
  }));
  return { notes, bars, length: (pickup + bars.length * 3) * beat };
}

export const CAROLS = [SILENT_NIGHT, O_CHRISTMAS_TREE].map(read);
