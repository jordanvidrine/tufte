const VERTEX = `
attribute vec2 a;
void main() { gl_Position = vec4(a, 0.0, 1.0); }
`;

// Starbursts over a blue glow, glass tendrils from a hub, light trails
// around it and a circuit board floor running to the horizon
const FRAGMENT = `
precision highp float;
uniform vec2 uSize;
uniform float uTime;
uniform vec2 uPointer;
uniform float uPulse;

const float TAU = 6.2831853;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash(i), hash(i + vec2(1, 0)), f.x),
    mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; }
  return v;
}

vec3 board(vec2 p, float horizon) {
  float depth = horizon - p.y;
  if (depth < 0.0) return vec3(0.0);
  vec2 w = vec2(p.x, 0.55) / (depth + 0.05);
  w.y += uTime * 0.035;
  vec3 c = vec3(0.0);
  for (int i = 0; i < 2; i++) {
    float s = i == 0 ? 2.2 : 5.5;
    vec2 g = w * vec2(s, s * 1.3), id = floor(g), f = fract(g);
    float r = hash(id + float(i) * 31.0);
    vec2 pad = vec2(0.08 + 0.3 * r, 0.12 + 0.25 * hash(id + 9.0));
    vec2 box = smoothstep(pad, pad + 0.05, f) * smoothstep(pad, pad + 0.05, 1.0 - f);
    float lit = pow(r, 7.0) * (0.75 + 0.25 * sin(uTime * (1.0 + 3.0 * r) + r * 40.0));
    c += box.x * box.y * mix(vec3(0.0, 0.05, 0.13), vec3(0.15, 0.85, 1.0), lit) * 0.9;
    float track = step(0.82, hash(vec2(id.x, 3.0 + float(i))));
    float line = smoothstep(0.05, 0.0, abs(f.x - 0.04));
    float run = fract(g.y * 0.09 + uTime * 0.35 * (0.5 + hash(vec2(id.x, 8.0))));
    c += track * line * vec3(0.2, 0.8, 1.0) * (0.12 + 2.0 * pow(run, 18.0));
  }
  float fade = smoothstep(0.0, 0.16, depth) * exp(-abs(p.x) * 1.1);
  return c * (0.25 + fade * 1.3) * smoothstep(0.0, 0.05, depth);
}

vec3 tendrils(vec2 q) {
  float r = length(q), a = atan(q.y, q.x);
  vec3 c = vec3(0.0);
  for (int i = 0; i < 11; i++) {
    float f = float(i), seed = hash(vec2(f, 4.2));
    float reach = 0.42 + 0.5 * seed;
    float bend = f * TAU / 11.0 + 0.5 * seed
      + r * 1.1 * sin(r * 4.0 + f * 2.1 + uTime * 0.22)
      + 0.10 * sin(r * 17.0 - uTime * 0.6 + f * 3.0);
    float off = mod(a - bend + TAU * 0.5, TAU) - TAU * 0.5;
    float d = off * r, taper = clamp(1.0 - r / reach, 0.0, 1.0);
    float width = 0.006 + 0.034 * taper * smoothstep(0.0, 0.18, r);
    float body = exp(-pow(d / width, 2.0)) * smoothstep(0.0, 0.25, taper);
    float grain = noise(vec2(d * 150.0 + f * 9.0, r * 9.0 - uTime * 0.25));
    float glint = pow(grain, 5.0) * 4.5;
    c += body * (vec3(0.0, 0.16, 0.30) * 0.6
      + mix(vec3(0.1, 0.75, 1.0), vec3(0.95, 0.98, 0.82), smoothstep(0.1, 0.5, r)) * glint);
  }
  return c;
}

vec3 trails(vec2 p) {
  vec3 c = vec3(0.0);
  for (int i = 0; i < 7; i++) {
    float f = float(i), turn = f * 0.83 + 0.12 * sin(uTime * 0.09 + f);
    mat2 m = mat2(cos(turn), -sin(turn), sin(turn), cos(turn));
    vec2 radii = vec2(0.42 + 0.09 * f, 0.16 + 0.05 * mod(f * 2.0, 5.0));
    vec2 e = m * (p - vec2(0.12 * sin(f * 2.0), 0.16)) / radii;
    float l = length(e), d = abs(l - 1.0) * radii.y;
    float head = pow(0.5 + 0.5 * cos(atan(e.y, e.x) - uTime * (0.25 + 0.05 * f) - f * 2.0), 14.0);
    c += vec3(0.05, 0.25, 1.0) * (0.0007 / (d + 0.0012)) * (0.22 + 1.6 * head);
    c += vec3(0.3, 0.8, 1.0) * (0.0006 / (d + 0.001)) * head;
  }
  return c;
}

vec3 stars(vec2 p) {
  vec3 c = vec3(0.0);
  for (int i = 0; i < 19; i++) {
    float f = float(i), a = hash(vec2(f, 1.7)), b = hash(vec2(f, 5.3)), s = hash(vec2(f, 9.1));
    vec2 at = vec2((a - 0.5) * 1.7, 0.46 - b * 0.55);
    at += 0.012 * vec2(sin(uTime * 0.3 + f), cos(uTime * 0.23 + f * 1.7));
    at -= uPointer * (0.01 + 0.03 * s);
    if (i == 0) { at = vec2(0.09, 0.09) - uPointer * 0.05; s = 1.7; }
    float size = (0.35 + 0.75 * s) * (0.85 + 0.15 * sin(uTime * (1.0 + 2.0 * a) + f * 4.0));
    vec2 v = p - at;
    float r = length(v), g = atan(v.y, v.x) + 0.35 + 0.05 * sin(uTime * 0.2 + f);
    float rays = pow(abs(cos(g * 4.0)), 90.0) * exp(-r * 15.0 / size)
      + 0.5 * pow(abs(cos(g * 2.0 + 0.6)), 200.0) * exp(-r * 9.0 / size);
    float warm = step(0.5, b);
    vec3 tint = mix(vec3(0.35, 0.85, 1.0), vec3(0.75, 1.0, 0.8), warm);
    c += vec3(1.0, 0.98, 0.95) * smoothstep(0.017 * size, 0.008 * size, r) * 2.0;
    c += tint * (rays * 0.9 + 0.00035 * size / (r * r + 0.0006));
    c += warm * vec3(1.0, 0.24, 0.12) * exp(-pow((r - 0.019 * size) / (0.007 * size), 2.0)) * 0.9;
  }
  return c;
}

void main() {
  vec2 p = (gl_FragCoord.xy - 0.5 * uSize) / uSize.y;
  vec2 hub = vec2(0.0, -0.03) - uPointer * 0.02;
  float haze = 0.55 + 0.9 * fbm(p * 2.6 + vec2(uTime * 0.02, -uTime * 0.03));

  vec3 c = vec3(0.022, 0.006, 0.018);
  c += vec3(0.0, 0.045, 0.30) * exp(-length(p * vec2(0.8, 1.0)) * 2.3) * haze;
  c += vec3(0.0, 0.42, 0.62) * exp(-length((p - vec2(0.0, 0.5)) * vec2(0.8, 1.0)) * 3.4) * haze;
  c += vec3(0.0, 0.45, 0.95) * exp(-length(p - hub) * 5.0) * (0.85 + 0.15 * sin(uTime * 0.8));
  c += board(p - uPointer * 0.008, -0.05);
  c += trails(p);
  c += tendrils(p - hub);
  c += stars(p);

  float ring = length(p - hub) - uPulse * 1.5;
  c += vec3(0.1, 0.7, 1.0) * exp(-pow(ring * 13.0, 2.0)) * exp(-uPulse * 2.4) * 0.9;

  c *= 1.0 - 0.8 * smoothstep(0.35, 1.0, length(p * vec2(0.75, 1.0)));
  c = 1.0 - exp(-c * 1.35);
  c += (hash(gl_FragCoord.xy + fract(uTime) * 91.0) - 0.5) * 0.045;
  gl_FragColor = vec4(c, 1.0);
}
`;

const FRAME_MS = 1000 / 30;
const MAX_WIDTH = 1440;
const PULSE_SECONDS = 3;
const SPARK_SPEED = 150;

// Cards the sparks run around. The content's is handled apart, as it scrolls
// with the window.
const CARDS = [
  ".has-sidebar-page .sidebar-wrapper",
  ".topic-split__list",
  ".activity-dock",
  ":is(.has-docked-chat, .has-content-chat) .chat-drawer-container",
  ".has-docked-composer #reply-control.open",
].join(", ");

function cornerRadius(element) {
  return parseFloat(getComputedStyle(element).borderTopLeftRadius) || 0;
}

/**
 * The alien mode's backdrop (alien-scene.gjs), drawn on two canvases: the
 * scene behind the see-through cards, and an overlay over the content card's
 * edges. The overlay repeats the scene in the gaps above and below that card,
 * hiding what scrolls past them, and runs sparks along every card's edge.
 */
export default class AlienScene {
  #back;
  #front;
  #gl;
  #ink;
  #uniforms = {};
  #frame = null;
  #last = 0;
  // As laid out: the window's own width counts its scrollbar
  #width = 0;
  #height = 0;
  #start = performance.now();
  #pulsedAt = -Infinity;
  #pointer = { x: 0, y: 0 };
  #eased = { x: 0, y: 0 };
  #still = window.matchMedia("(prefers-reduced-motion: reduce)");

  #resize = () => {
    this.#width = this.#front.clientWidth;
    this.#height = this.#front.clientHeight;
    const scale = Math.min(1, MAX_WIDTH / this.#width);
    this.#back.width = Math.round(this.#width * scale);
    this.#back.height = Math.round(this.#height * scale);
    const density = Math.min(window.devicePixelRatio || 1, 2);
    this.#front.width = Math.round(this.#width * density);
    this.#front.height = Math.round(this.#height * density);
    this.#draw(performance.now());
  };

  #follow = (event) => {
    this.#pointer.x = event.clientX / window.innerWidth - 0.5;
    this.#pointer.y = 0.5 - event.clientY / window.innerHeight;
  };

  #wake = () => {
    cancelAnimationFrame(this.#frame);
    if (!document.hidden) {
      this.#frame = requestAnimationFrame(this.#tick);
    }
  };

  // cards as they come and go
  #tick = (now) => {
    this.#frame = requestAnimationFrame(this.#tick);
    if (now - this.#last < FRAME_MS - 2) {
      return;
    }
    this.#last = now;
    this.#draw(now);
  };

  /**
   * @param {HTMLCanvasElement} back
   * @param {HTMLCanvasElement} front
   */
  constructor(back, front) {
    this.#back = back;
    this.#front = front;
    this.#ink = front.getContext("2d");
    this.#gl = back.getContext("webgl", {
      alpha: false,
      antialias: false,
      powerPreference: "low-power",
    });
  }

  /** @returns {boolean} Whether the scene could be drawn, and now runs. */
  start() {
    if (!this.#gl || !this.#ink || !this.#compile()) {
      return false;
    }
    window.addEventListener("resize", this.#resize);
    window.addEventListener("pointermove", this.#follow, { passive: true });
    document.addEventListener("visibilitychange", this.#wake);
    this.#still.addEventListener("change", this.#wake);
    this.#resize();
    this.#wake();
    return true;
  }

  stop() {
    cancelAnimationFrame(this.#frame);
    window.removeEventListener("resize", this.#resize);
    window.removeEventListener("pointermove", this.#follow);
    document.removeEventListener("visibilitychange", this.#wake);
    this.#still.removeEventListener("change", this.#wake);
    this.#gl?.getExtension("WEBGL_lose_context")?.loseContext();
  }

  /** Sends a ring of light out from the scene's hub. */
  pulse() {
    this.#pulsedAt = performance.now();
  }

  // Without motion the scene holds still, but the overlay still follows the

  #draw(now) {
    const moving = !this.#still.matches;
    const seconds = moving ? (now - this.#start) / 1000 + 20 : 20;
    this.#eased.x += (this.#pointer.x - this.#eased.x) * 0.05;
    this.#eased.y += (this.#pointer.y - this.#eased.y) * 0.05;
    const pulse = Math.min((now - this.#pulsedAt) / 1000, PULSE_SECONDS);

    const gl = this.#gl;
    const { width, height } = this.#back;
    gl.viewport(0, 0, width, height);
    gl.uniform2f(this.#uniforms.uSize, width, height);
    gl.uniform1f(this.#uniforms.uTime, seconds);
    gl.uniform2f(
      this.#uniforms.uPointer,
      moving ? this.#eased.x : 0,
      moving ? this.#eased.y : 0
    );
    gl.uniform1f(this.#uniforms.uPulse, moving ? pulse : PULSE_SECONDS);
    gl.drawArrays(gl.TRIANGLES, 0, 3);

    // In the same frame, while the scene's pixels can still be read
    this.#drawOverlay(moving ? seconds : null);
  }

  #drawOverlay(seconds) {
    // A scrollbar that comes or goes doesn't resize the window
    if (this.#front.clientWidth !== this.#width) {
      this.#resize();
      return;
    }

    const ink = this.#ink;
    ink.setTransform(
      this.#front.width / this.#width,
      0,
      0,
      this.#front.height / this.#height,
      0,
      0
    );
    ink.clearRect(0, 0, this.#width, this.#height);

    const cards = [...document.querySelectorAll(CARDS)].map((card) => ({
      box: card.getBoundingClientRect(),
      radius: cornerRadius(card),
    }));
    const outlet = document.getElementById("main-outlet");
    if (outlet) {
      const gap = parseFloat(getComputedStyle(outlet.parentElement).paddingTop);
      const { left, width } = outlet.getBoundingClientRect();
      const content = {
        box: new DOMRect(left, gap, width, this.#height - 2 * gap),
        radius: cornerRadius(outlet),
      };
      this.#maskGaps(content);
      cards.push(content);
    }

    if (seconds !== null) {
      cards.forEach((card, index) => this.#spark(card, seconds, index));
    }
  }

  #maskGaps({ box, radius }) {
    const ink = this.#ink;
    const band = box.y + radius;
    ink.save();
    ink.beginPath();
    ink.rect(box.x, 0, box.width, band);
    ink.rect(box.x, this.#height - band, box.width, band);
    ink.clip();
    ink.drawImage(this.#back, 0, 0, this.#width, this.#height);
    ink.globalCompositeOperation = "destination-out";
    ink.beginPath();
    ink.roundRect(box.x, box.y, box.width, box.height, radius);
    ink.fill();
    ink.restore();
  }

  // Along the middle of the card's one pixel border
  #spark({ box, radius }, seconds, index) {
    const width = box.width - 1;
    const height = box.height - 1;
    const bend = Math.max(0, radius - 0.5);
    if (width < 40 || height < 40) {
      return;
    }
    const ink = this.#ink;
    const around = 2 * (width + height) - (8 - 2 * Math.PI) * bend;
    const head = (seconds * SPARK_SPEED + index * 700) % around;
    ink.save();
    ink.shadowColor = "#19b4ff";
    ink.beginPath();
    ink.roundRect(box.x + 0.5, box.y + 0.5, width, height, bend);
    // A long faint tail under a short bright head
    for (const [length, line, blur, color] of [
      [160, 1, 8, "rgb(25 180 255 / 60%)"],
      [70, 1.5, 10, "rgb(110 220 255 / 85%)"],
      [16, 2, 12, "#f2fdff"],
    ]) {
      ink.setLineDash([length, around - length]);
      ink.lineDashOffset = length - head;
      ink.lineWidth = line;
      ink.shadowBlur = blur;
      ink.strokeStyle = color;
      ink.stroke();
    }
    ink.restore();
  }

  #compile() {
    const gl = this.#gl;
    const program = gl.createProgram();
    for (const [type, source] of [
      [gl.VERTEX_SHADER, VERTEX],
      [gl.FRAGMENT_SHADER, FRAGMENT],
    ]) {
      const shader = gl.createShader(type);
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      gl.attachShader(program, shader);
    }
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
      return false;
    }
    gl.useProgram(program);

    // One triangle over the whole canvas
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(
      gl.ARRAY_BUFFER,
      new Float32Array([-1, -1, 3, -1, -1, 3]),
      gl.STATIC_DRAW
    );
    const corner = gl.getAttribLocation(program, "a");
    gl.enableVertexAttribArray(corner);
    gl.vertexAttribPointer(corner, 2, gl.FLOAT, false, 0, 0);
    for (const name of ["uSize", "uTime", "uPointer", "uPulse"]) {
      this.#uniforms[name] = gl.getUniformLocation(program, name);
    }
    return true;
  }
}
