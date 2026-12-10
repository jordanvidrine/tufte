import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import getURL from "discourse/lib/get-url";
import optionalService from "discourse/lib/optional-service";
import { userPath } from "discourse/lib/url";
import { isAppFrame } from "../lib/app-frame";

const LAST_CHAT_KEY = "tufte_siderail_last_chat";
const LAST_DM_KEY = "tufte_siderail_last_dm";
const CHANNEL_ID_PATTERN = /\/chat\/c\/[^/]+\/(\d+)/;

/**
 * The siderail's state (siderail.gjs): which of its places the current page
 * belongs to, and where each place leads. Chat and direct messages each
 * return to the last page of theirs that was open.
 */
export default class Siderail extends Service {
  @service currentUser;
  @service keyValueStore;
  @service router;
  @service siteSettings;
  @optionalService chat;
  @optionalService chatChannelsManager;

  // Kept across reloads, which would otherwise send chat to the last
  // channel of either kind
  @tracked lastChatUrl = this.keyValueStore.get(LAST_CHAT_KEY) ?? null;
  @tracked lastDmUrl = this.keyValueStore.get(LAST_DM_KEY) ?? null;

  #remember = () => {
    const url = getURL(this.router.currentURL.split("?")[0]);
    if (this.mode === "chat") {
      this.lastChatUrl = url;
      this.keyValueStore.set({ key: LAST_CHAT_KEY, value: url });
    } else if (this.mode === "dms") {
      this.lastDmUrl = url;
      this.keyValueStore.set({ key: LAST_DM_KEY, value: url });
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

  /** @returns {"home" | "chat" | "dms" | "ai" | "messages" | "admin"} */
  get mode() {
    const name = this.router.currentRouteName ?? "";

    if (name === "chat" || name.startsWith("chat.")) {
      const isDm =
        name.startsWith("chat.direct-messages") ||
        name.startsWith("chat.new-message") ||
        this.#routeChannel?.isDirectMessageChannel;
      return isDm ? "dms" : "chat";
    }

    if (name.startsWith("admin")) {
      return "admin";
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

  get showAdmin() {
    return !!this.currentUser?.staff;
  }

  get homeUrl() {
    return getURL("/");
  }

  // Core's chat page leads to the last channel, which may be a direct message
  get chatUrl() {
    if (this.#canReturnTo(this.lastChatUrl, false)) {
      return this.lastChatUrl;
    }

    const channel =
      this.chatChannelsManager?.publicMessageChannelsByActivity[0];
    return channel
      ? this.router.urlFor("chat.channel", ...channel.routeModels)
      : getURL("/chat/browse");
  }

  // Core's direct messages page leads to the last channel on desktop, so this
  // opens the latest conversation, or starts one
  get dmsUrl() {
    if (this.#canReturnTo(this.lastDmUrl, true)) {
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

  get adminUrl() {
    return getURL("/admin");
  }

  get messagesUrl() {
    return userPath(`${this.currentUser?.username_lower}/messages`);
  }

  // A channel left or deleted since is no way back
  #canReturnTo(url, isDm) {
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
    return (
      !!channel?.currentUserMembership?.following &&
      !!channel.isDirectMessageChannel === isDm
    );
  }

  // From the route rather than chat's active channel, which changes after
  // the route does
  get #routeChannel() {
    let route = this.router.currentRoute;
    while (route && !route.params?.channelId) {
      route = route.parent;
    }
    const id = Number(route?.params.channelId);
    return id
      ? this.chatChannelsManager?.channels.find((channel) => channel.id === id)
      : null;
  }
}
