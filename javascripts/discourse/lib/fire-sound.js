/**
 * A crackling fire, made as it plays: a low rumble and a hiss under it, both
 * of noise, and crackles over them, each a few milliseconds of it. Silent
 * until the page has been clicked, as browsers have it, and while its tab is
 * hidden.
 */
export default class FireSound {
  #context = null;
  #out = null;
  #noise = null;

  #wake = () => {
    if (document.hidden) {
      this.#context.suspend();
    } else {
      this.#context.resume();
    }
  };

  start() {
    if (!window.AudioContext) {
      return;
    }
    const context = (this.#context = new AudioContext());
    this.#out = context.createGain();
    this.#out.gain.value = 0;
    this.#out.connect(context.destination);
    this.#noise = this.#buffer(2, () => Math.random() * 2 - 1);

    let drift = 0;
    const deep = this.#buffer(5, () => {
      drift = (drift + 0.02 * (Math.random() * 2 - 1)) / 1.02;
      return drift * 3.5;
    });
    this.#play(deep, "lowpass", 320, 0.5);
    this.#play(this.#noise, "bandpass", 2600, 0.012);

    for (const name of ["pointerdown", "keydown", "visibilitychange"]) {
      document.addEventListener(name, this.#wake);
    }
  }

  stop() {
    for (const name of ["pointerdown", "keydown", "visibilitychange"]) {
      document.removeEventListener(name, this.#wake);
    }
    this.#context?.close();
    this.#context = null;
  }

  /**
   * @param {boolean} muted
   * @param {number} elapsed - Seconds since the last.
   */
  update(muted, elapsed) {
    if (this.#context?.state !== "running") {
      return;
    }
    const loudness = muted ? 0 : 0.68;
    this.#out.gain.setTargetAtTime(loudness, this.#context.currentTime, 0.25);
    if (muted) {
      return;
    }
    let due = 10.5 * elapsed;
    while (Math.random() < due) {
      this.#crackle(0.05 + 0.3 * Math.random() ** 3);
      due--;
    }
  }

  /** A louder one, and a few after it. */
  pop() {
    if (this.#context?.state !== "running") {
      return;
    }
    this.#crackle(0.7, { pitch: 500 + Math.random() * 500, length: 0.05 });
    const after = 2 + Math.floor(Math.random() * 5);
    for (let i = 0; i < after; i++) {
      this.#crackle(0.25 * Math.random(), {
        wait: 0.03 + Math.random() * 0.25,
      });
    }
  }

  #crackle(
    loudness,
    {
      pitch = 1200 + Math.random() * 4800,
      length = 0.004 + Math.random() * 0.018,
      wait = Math.random() * 0.06,
    } = {}
  ) {
    const context = this.#context;
    const at = context.currentTime + wait;
    const source = context.createBufferSource();
    const filter = context.createBiquadFilter();
    const gain = context.createGain();
    source.buffer = this.#noise;
    filter.type = "bandpass";
    filter.frequency.value = pitch;
    filter.Q.value = 1.2;
    gain.gain.setValueAtTime(Math.max(loudness, 0.001), at);
    gain.gain.exponentialRampToValueAtTime(0.0001, at + length);
    source.connect(filter).connect(gain).connect(this.#out);
    source.start(at, Math.random() * 1.7, length + 0.01);
  }

  #play(buffer, type, pitch, loudness) {
    const source = this.#context.createBufferSource();
    const filter = this.#context.createBiquadFilter();
    const gain = this.#context.createGain();
    source.buffer = buffer;
    source.loop = true;
    filter.type = type;
    filter.frequency.value = pitch;
    gain.gain.value = loudness;
    source.connect(filter).connect(gain).connect(this.#out);
    source.start();
  }

  #buffer(seconds, sample) {
    const { sampleRate } = this.#context;
    const buffer = this.#context.createBuffer(
      1,
      seconds * sampleRate,
      sampleRate
    );
    const data = buffer.getChannelData(0);
    for (let i = 0; i < data.length; i++) {
      data[i] = sample();
    }
    return buffer;
  }
}
