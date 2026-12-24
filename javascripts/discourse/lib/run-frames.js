/**
 * Draws at a steady rate, and rests while the tab is hidden, as animation
 * frames do.
 *
 * @param {number} rate - Frames a second.
 * @param {(elapsed: number, now: number) => void} draw - Both in seconds.
 * @returns {() => void} Stops it.
 */
export function runFrames(rate, draw) {
  const every = 1000 / rate;
  let last = null;
  let frame;

  const tick = (now) => {
    frame = requestAnimationFrame(tick);
    // A little early is on time, or a slower rate would slip to the next frame
    if (last !== null && now - last < every - 4) {
      return;
    }
    const elapsed = last === null ? 0 : Math.min(now - last, 500);
    last = now;
    draw(elapsed / 1000, now / 1000);
  };

  frame = requestAnimationFrame(tick);
  return () => cancelAnimationFrame(frame);
}
