import { CAROLS } from "./carols";

const BETWEEN_SONGS = 1.6;
// Ahead of time, as a hidden tab's timers come a second apart
const AHEAD = 2.5;

/**
 * The radio by Christmas mode's fire: a song of the user's own
 * (radio-song.js), or carols it plays itself, heard as an old transistor set
 * would have it. That's one small speaker, with no lows or highs, pushed a
 * little too hard, over static, with a pitch that wavers.
 */
export default class Radio {
  #context = null;
  #volume;
  #music;
  #timer = null;
  #player = null;
  #scheduled = [];

  /** @param {Blob | null} song */
  start(song) {
    if (!window.AudioContext) {
      return;
    }
    const context = (this.#context = new AudioContext());
    const now = context.currentTime;
    this.#volume = this.#gain(0.9);
    this.#volume.connect(context.destination);
    this.#music = this.#gain(0);
    this.#music.channelCount = 1;
    this.#music.channelCountMode = "explicit";
    this.#buildSpeaker();
    this.#tuneIn(now);
    // Once it has found the station
    this.#music.gain.setValueAtTime(0, now + 0.5);
    this.#music.gain.linearRampToValueAtTime(1, now + 1.3);

    if (song) {
      this.#playSong(song);
    } else {
      this.#playCarols(now + 0.9);
    }
  }

  stop() {
    const context = this.#context;
    if (!context) {
      return;
    }
    this.#context = null;
    clearInterval(this.#timer);
    this.#volume.gain.setTargetAtTime(0, context.currentTime, 0.04);
    const player = this.#player;
    this.#player = null;
    setTimeout(() => {
      if (player) {
        player.pause();
        URL.revokeObjectURL(player.src);
      }
      context.close();
    }, 250);
  }

  #buildSpeaker() {
    const context = this.#context;
    // Its pitch wavers with how late it's heard
    const waver = context.createDelay(0.05);
    waver.delayTime.value = 0.008;
    this.#sway(0.55, 0.0011, waver.delayTime);
    this.#sway(6.3, 0.00005, waver.delayTime);

    const push = context.createWaveShaper();
    push.curve = Float32Array.from({ length: 1024 }, (_, i) =>
      Math.tanh((i / 511.5 - 1) * 2.4)
    );

    // The signal comes and goes a little
    const fade = this.#gain(0.5);
    this.#sway(0.13, 0.05, fade.gain);

    [
      waver,
      this.#filter("highpass", 380),
      this.#filter("highpass", 380),
      this.#filter("peaking", 1300, 7),
      push,
      this.#filter("lowpass", 2900),
      this.#filter("lowpass", 3400),
      fade,
      this.#volume,
    ].reduce((from, to) => from.connect(to), this.#music);
  }

  // Static, loud until it's on the station, and a whistle across the dial
  #tuneIn(now) {
    const context = this.#context;
    const { sampleRate } = context;
    const buffer = context.createBuffer(1, sampleRate * 3, sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < data.length; i++) {
      const crackle = Math.random() < 0.00012 ? 9 : 1;
      data[i] = (Math.random() * 2 - 1) * crackle;
    }
    const hiss = context.createBufferSource();
    hiss.buffer = buffer;
    hiss.loop = true;
    const level = this.#gain(0.2);
    level.gain.setTargetAtTime(0.014, now + 0.55, 0.2);
    hiss
      .connect(this.#filter("bandpass", 1700))
      .connect(level)
      .connect(this.#volume);
    hiss.start();

    const whistle = context.createOscillator();
    whistle.frequency.setValueAtTime(2400, now);
    whistle.frequency.exponentialRampToValueAtTime(500, now + 0.75);
    const faint = this.#gain(0.025);
    faint.gain.setTargetAtTime(0, now + 0.55, 0.07);
    whistle.connect(faint).connect(this.#volume);
    whistle.start(now);
    whistle.stop(now + 1.2);
  }

  #playSong(song) {
    this.#player = new Audio(URL.createObjectURL(song));
    this.#player.loop = true;
    // Recordings are louder than the carols
    this.#context
      .createMediaElementSource(this.#player)
      .connect(this.#gain(0.4))
      .connect(this.#music);
    this.#player.play().catch(() => {});
  }

  #playCarols(start) {
    let next = 0;
    let at = start;
    const fill = () => {
      const until = this.#context.currentTime + AHEAD;
      while (at < until) {
        const carol = CAROLS[next++ % CAROLS.length];
        const from = at;
        this.#scheduled.push(
          ...carol.notes.map((note) => ({
            at: from + note.at,
            play: (time) => this.#sing(time, note),
          })),
          ...carol.bars.map((bar) => ({
            at: from + bar.at,
            play: (time) => this.#accompany(time, bar),
          }))
        );
        at += carol.length + BETWEEN_SONGS;
      }
      this.#scheduled = this.#scheduled.filter((part) => {
        if (part.at >= until) {
          return true;
        }
        part.play(part.at);
        return false;
      });
    };
    fill();
    this.#timer = setInterval(fill, 400);
  }

  // The tune, on something between a clarinet and strings, with a music box
  // over it
  #sing(at, { length, pitch }) {
    const context = this.#context;
    const vibrato = this.#gain(0);
    vibrato.gain.setValueAtTime(0, at);
    vibrato.gain.linearRampToValueAtTime(pitch * 0.007, at + 0.45);
    const wobble = context.createOscillator();
    wobble.frequency.value = 5.4;
    wobble.connect(vibrato);
    wobble.start(at);
    wobble.stop(at + length + 0.3);

    const soft = this.#filter("lowpass", 1900);
    const level = this.#gain(0);
    level.gain.setValueAtTime(0, at);
    level.gain.linearRampToValueAtTime(0.2, at + 0.07);
    level.gain.setTargetAtTime(0.13, at + 0.1, 0.4);
    level.gain.setTargetAtTime(0, at + length * 0.93, 0.07);
    soft.connect(level).connect(this.#music);
    for (const [type, detune] of [
      ["triangle", 0],
      ["sawtooth", 6],
      ["sawtooth", -7],
    ]) {
      const voice = this.#tone(type, pitch, at, length + 0.3);
      voice.detune.value = detune;
      vibrato.connect(voice.frequency);
      voice.connect(this.#gain(type === "triangle" ? 0.8 : 0.3)).connect(soft);
    }

    this.#pluck(at, pitch * 2, 0.07, 0.35);
  }

  // A low note on the first beat, the chord on the others, and strings
  // held under them
  #accompany(at, { length, pitches }) {
    this.#pluck(at, pitches[0], 0.3, 0.3);
    for (const beat of [1, 2]) {
      for (const pitch of pitches) {
        this.#pluck(at + (beat * length) / 3, pitch * 2, 0.06, 0.16);
      }
    }
    for (const pitch of pitches) {
      const level = this.#gain(0);
      level.gain.setValueAtTime(0, at);
      level.gain.linearRampToValueAtTime(0.035, at + 0.3);
      level.gain.setTargetAtTime(0, at + length * 0.95, 0.12);
      this.#tone("sawtooth", pitch * 2, at, length + 0.6)
        .connect(this.#filter("lowpass", 1200))
        .connect(level)
        .connect(this.#music);
    }
  }

  #pluck(at, pitch, loudness, ring) {
    const level = this.#gain(0);
    level.gain.setValueAtTime(0, at);
    level.gain.linearRampToValueAtTime(loudness, at + 0.008);
    level.gain.setTargetAtTime(0, at + 0.01, ring);
    this.#tone("triangle", pitch, at, ring * 6)
      .connect(level)
      .connect(this.#music);
  }

  #tone(type, pitch, at, length) {
    const tone = this.#context.createOscillator();
    tone.type = type;
    tone.frequency.value = pitch;
    tone.start(at);
    tone.stop(at + length);
    return tone;
  }

  #sway(rate, depth, param) {
    const sway = this.#context.createOscillator();
    sway.frequency.value = rate;
    sway.connect(this.#gain(depth)).connect(param);
    sway.start();
  }

  #gain(value) {
    const gain = this.#context.createGain();
    gain.gain.value = value;
    return gain;
  }

  #filter(type, pitch, boost = 0) {
    const filter = this.#context.createBiquadFilter();
    filter.type = type;
    filter.frequency.value = pitch;
    filter.gain.value = boost;
    return filter;
  }
}
