import { isAppFrame } from "./app-frame";

/**
 * Whether the page has room for a docked card beside the content.
 *
 * @param {import("@ember/owner").default} owner
 * @returns {boolean}
 */
export function isDockAvailable(owner) {
  return isAppFrame(owner) && owner.lookup("service:capabilities").viewport.lg;
}
