import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import getURL from "discourse/lib/get-url";
import optionalService from "discourse/lib/optional-service";
import { userPath } from "discourse/lib/url";
import { isAppFrame } from "../lib/app-frame";

const AI_CONVERSATIONS_PANEL = "ai-conversations";
const LAST_CHAT_KEY = "tufte_siderail_last_chat";
const CHANNEL_ID_PATTERN = /\/chat\/c\/[^/]+\/(\d+)/;

/**
 * The siderail's state (siderail.gjs): which of its places the current page
 * belongs to, and where each place leads. Chat returns to the last page of
 * its that was open, a channel or a direct message.
 */
export default class Siderail extends Service {
  @service currentUser;
  @service keyValueStore;
  @service router;
  @service sidebarState;
  @service siteSettings;
  @optionalService chat;
  @optionalService chatChannelsManager;

  // Kept across reloads, which would otherwise lose chat's pages that aren't
  // a channel, like browsing channels
  @tracked lastChatUrl = this.keyValueStore.get(LAST_CHAT_KEY) ?? null;

  #remember = () => {
    if (this.mode !== "chat") {
      return;
    }
    const url = getURL(this.router.currentURL.split("?")[0]);
    this.lastChatUrl = url;
    this.keyValueStore.set({ key: LAST_CHAT_KEY, value: url });
  };

  constructor() {
    super(...arguments);
    this.router.on("routeDidChange", this.#remember);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off("routeDidChange", this.#remember);
  }

  /** Whether the rail shows: in the app frame, for a signed-in user. */
  get active() {
    return !!this.currentUser && isAppFrame(getOwner(this));
  }

  /** @returns {"home" | "chat" | "ai" | "messages" | "admin"} */
  get mode() {
    const name = this.router.currentRouteName ?? "";

    if (name === "chat" || name.startsWith("chat.")) {
      return "chat";
    }

    if (name.startsWith("admin")) {
      return "admin";
    }

    // A conversation is a topic: the AI bot's sidebar, which it forces
    // there, tells it apart
    if (
      name.startsWith("discourse-ai-bot") ||
      (this.sidebarState.isForcingSidebar &&
        this.sidebarState.forcingSidebarPanel === AI_CONVERSATIONS_PANEL)
    ) {
      return "ai";
    }

    if (name.startsWith("userPrivateMessages")) {
      return "messages";
    }

    return "home";
  }

  get showChat() {
    return !!this.chat?.userCanChat;
  }

  // As the AI bot's own sidebar link decides
  get showAi() {
    const user = this.currentUser;
    if (
      !this.siteSettings.ai_bot_enabled ||
      (!user?.ai_available_llm_models && !user?.ai_enabled_chat_bots)
    ) {
      return false;
    }

    return !!user.ai_enabled_agents?.some(
      (agent) =>
        agent.allow_personal_messages &&
        (agent.external_bot ||
          agent.has_default_llm ||
          user.ai_available_llm_models?.length)
    );
  }

  get showAdmin() {
    return !!this.currentUser?.staff;
  }

  get homeUrl() {
    return getURL("/");
  }

  // Otherwise the busiest channel, or the latest conversation
  get chatUrl() {
    if (this.#canReturnTo(this.lastChatUrl)) {
      return this.lastChatUrl;
    }

    const manager = this.chatChannelsManager;
    const channel =
      manager?.publicMessageChannelsByActivity[0] ??
      manager?.directMessageChannels[0];
    return channel
      ? this.router.urlFor("chat.channel", ...channel.routeModels)
      : getURL("/chat/browse");
  }

  get aiUrl() {
    return getURL("/discourse-ai/ai-bot/conversations");
  }

  get adminUrl() {
    return getURL("/admin");
  }

  get messagesUrl() {
    return userPath(`${this.currentUser?.username_lower}/messages`);
  }

  // A channel left or deleted since is no way back
  #canReturnTo(url) {
    if (!url) {
      return false;
    }

    const id = Number(url.match(CHANNEL_ID_PATTERN)?.[1]);
    if (!id) {
      return true;
    }

    const channel = this.chatChannelsManager?.channels.find(
      (candidate) => candidate.id === id
    );
    return !!channel?.currentUserMembership?.following;
  }
}
