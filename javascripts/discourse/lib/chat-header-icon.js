let chatHeaderIcon = null;

/**
 * Chat's header icon component. The header drops it
 * (remove-header-icons.js), and the sidebar's user panel renders it instead.
 *
 * @returns {typeof import("@glimmer/component").default | null} Null when
 *   chat is off or the user can't chat.
 */
export function getChatHeaderIcon() {
  return chatHeaderIcon;
}

/**
 * @param {typeof import("@glimmer/component").default | undefined} component
 */
export function setChatHeaderIcon(component) {
  chatHeaderIcon = component ?? null;
}
