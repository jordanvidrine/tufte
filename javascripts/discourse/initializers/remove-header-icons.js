import { withPluginApi } from "discourse/lib/plugin-api";
import { setChatHeaderIcon } from "../lib/chat-header-icon";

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

  // Chat lives in the sidebar, so its header icon and Discourse AI's go.
  // Chat's moves to the sidebar's user panel.
  initialize() {
    withPluginApi((api) => {
      setChatHeaderIcon(
        api.headerIcons.entries().find(([key]) => key === "chat")?.[1]
      );
      api.headerIcons.delete("chat");
      api.headerIcons.delete("ai");
    });
  },
};
