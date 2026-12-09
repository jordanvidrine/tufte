import { get } from "@ember/object";

/**
 * Whether the page uses the app frame (app-frame.scss): wide desktop, where
 * the site header is hidden and the sidebar and content sit in cards.
 *
 * Core sets `narrowDesktopView` with a classic `set` on an untracked
 * property, so it is read through `get` to follow window resizes.
 *
 * @param {import("@ember/owner").default} owner
 * @returns {boolean}
 */
export function isAppFrame(owner) {
  const site = owner.lookup("service:site");
  const navigationMenu = owner.lookup("service:navigation-menu");

  return (
    site.desktopView &&
    !get(site, "narrowDesktopView") &&
    !navigationMenu.isDesktopDropdownMode
  );
}
