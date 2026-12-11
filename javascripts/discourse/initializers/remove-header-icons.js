import { withPluginApi } from "discourse/lib/plugin-api";

// Chat and Discourse AI add their header icons from their own initializers, so
// this runs after them. Ember rejects an `after` naming a missing initializer,
// so only installed plugins are listed.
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

  // A getter because the theme's top-level code runs before plugin modules
  // are defined; Ember reads this later, at registration.
  get after() {
    return [
      "inject-objects",
      ...Object.entries(PLUGIN_INITIALIZERS)
        .filter(([, module]) => pluginLoaded(module))
        .map(([name]) => name),
    ];
  },

  // Chat and Discourse AI are places in the siderail, so their header icons
  // go. Chat's unread indicator moves to its place there.
  initialize() {
    withPluginApi((api) => {
      api.headerIcons.delete("chat");
      api.headerIcons.delete("ai");
    });
  },
};
