import { get } from "@ember/object";

/**
 * Whether the page is laid out as the app frame (app-frame.scss): wide
 * desktop, where the site header is reduced to its search field and the
 * sidebar and content sit in cards. Narrow desktop and mobile keep core's
 * header and slide-in sidebar.
 *
 * Core flips `narrowDesktopView` with a classic `set` on a property that is
 * not tracked, so it is read through `get` to follow window resizes.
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
