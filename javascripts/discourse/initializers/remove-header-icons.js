import { withPluginApi } from "discourse/lib/plugin-api";

// Chat and Discourse AI register their header icons from their own
// initializers, which may run after a theme's api-initializers would, so the
// removal is ordered after them. Ember rejects an `after` naming an
// initializer that does not exist, so a plugin that is not installed is left
// out of the list.
const PLUGIN_INITIALIZERS = {
  "chat-setup": "discourse/plugins/chat/discourse/initializers/chat-setup",
  "discourse-ai-bot-replies":
    "discourse/plugins/discourse-ai/discourse/initializers/ai-bot-replies",
};

function pluginLoaded(module) {
  return !!globalThis.requirejs?.entries?.[module];
}

export default {
  name: "basic-remove-header-icons",

  // A getter rather than a value: Ember reads this when the initializer is
  // registered, once every bundle has loaded. The theme bundle's top-level
  // code runs earlier, before the plugins' modules are defined.
  get after() {
    return [
      "inject-objects",
      ...Object.entries(PLUGIN_INITIALIZERS)
        .filter(([, module]) => pluginLoaded(module))
        .map(([name]) => name),
    ];
  },

  // Chat's channels and messages live in the sidebar (core's combined
  // sidebar, per the chat_separate_sidebar_mode setting), so the header icons
  // chat and Discourse AI add are not rendered at all. Deleting an
  // unregistered key is a no-op.
  initialize() {
    withPluginApi((api) => {
      api.headerIcons.delete("chat");
      api.headerIcons.delete("ai");
    });
  },
};
