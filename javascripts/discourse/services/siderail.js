import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import getURL from "discourse/lib/get-url";
import optionalService from "discourse/lib/optional-service";
import { userPath } from "discourse/lib/url";
import { isAppFrame } from "../lib/app-frame";

/**
 * The siderail's state (siderail.gjs): which of its places the current page
 * belongs to, and where each place leads. Chat and direct messages each
 * return to the last page of theirs that was open.
 */
export default class Siderail extends Service {
  @service currentUser;
  @service router;
  @service siteSettings;
  @optionalService chat;
  @optionalService chatChannelsManager;

  @tracked lastChatUrl = null;
  @tracked lastDmUrl = null;

  #remember = () => {
    const url = getURL(this.router.currentURL);
    if (this.mode === "chat") {
      this.lastChatUrl = url;
    } else if (this.mode === "dms") {
      this.lastDmUrl = url;
    }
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

  /** @returns {"home" | "chat" | "dms" | "ai" | "messages"} */
  get mode() {
    const name = this.router.currentRouteName ?? "";

    if (name === "chat" || name.startsWith("chat.")) {
      const isDm =
        name.startsWith("chat.direct-messages") ||
        name.startsWith("chat.new-message") ||
        this.chat?.activeChannel?.isDirectMessageChannel;
      return isDm ? "dms" : "chat";
    }

    if (name.startsWith("discourse-ai-bot")) {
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

  get homeUrl() {
    return getURL("/");
  }

  get chatUrl() {
    return this.lastChatUrl ?? getURL("/chat");
  }

  // Core's direct messages page leads to the last channel on desktop, so this
  // opens the latest conversation, or starts one
  get dmsUrl() {
    if (this.lastDmUrl) {
      return this.lastDmUrl;
    }

    const latest = this.chatChannelsManager?.directMessageChannels[0];
    return latest
      ? this.router.urlFor("chat.channel", ...latest.routeModels)
      : getURL("/chat/new-message");
  }

  get aiUrl() {
    return getURL("/discourse-ai/ai-bot/conversations");
  }

  get messagesUrl() {
    return userPath(`${this.currentUser?.username_lower}/messages`);
  }
}
