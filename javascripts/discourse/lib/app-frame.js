import { get } from "@ember/object";

// Core's full-page forms, which keep its own layout (app-frame.scss)
const PLAIN_ROUTES =
  /^(?:login|signup|activate-account|account-created|wizard)(?:\.|$)|^discovery\.login-required$/;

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
  const routeName = owner.lookup("service:router").currentRouteName ?? "";

  return (
    site.desktopView &&
    !get(site, "narrowDesktopView") &&
    !navigationMenu.isDesktopDropdownMode &&
    !PLAIN_ROUTES.test(routeName)
  );
}
