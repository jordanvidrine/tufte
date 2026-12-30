import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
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
  @service chatDock;
  @service currentUser;
  @service keyValueStore;
  @service router;
  @service sidebarState;
  @service siteSettings;
  @optionalService chat;
  @optionalService chatChannelsManager;
  @optionalService chatTrackingStateManager;
  @optionalService liveRooms;

  // Kept across reloads, which would otherwise lose chat's pages that aren't
  // a channel, like browsing channels
  @tracked lastChatUrl = this.keyValueStore.get(LAST_CHAT_KEY) ?? null;

  #remember = () => {
    if (this.#onChatPage) {
      this.rememberChat(this.router.currentURL);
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

  get #onChatPage() {
    const name = this.router.currentRouteName;
    return name === "chat" || !!name?.startsWith("chat.");
  }

  /** @returns {"home" | "chat" | "live" | "ai" | "messages" | "admin"} */
  get mode() {
    const name = this.router.currentRouteName ?? "";

    // Chat can also have the content's place while a topic is the page
    if (this.#onChatPage || this.chatDock.inContent) {
      return "chat";
    }

    if (name === "live-room" || name === "live-room-invite") {
      return "live";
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

  /**
   * Chat's unread badge, by the user's chat indicator preference, as chat's
   * header icon shows it: a count of mentions and direct messages, or a dot
   * for other unread messages. None while notifications are paused.
   *
   * @returns {{ count: string } | { dot: true } | null}
   */
  get chatBadge() {
    const tracking = this.chatTrackingStateManager;
    const preference =
      this.currentUser?.user_option?.chat_header_indicator_preference;
    if (
      !tracking ||
      preference === "never" ||
      this.currentUser?.isInDoNotDisturb()
    ) {
      return null;
    }

    const urgent =
      preference === "only_mentions"
        ? tracking.allChannelMentionCount()
        : tracking.allChannelUrgentCount();
    if (urgent > 0) {
      return { count: urgent > 99 ? "99+" : String(urgent) };
    }

    const hasUnread =
      tracking.publicChannelUnreadCount() > 0 || tracking.hasUnreadThreads();
    return preference === "all_new" && hasUnread ? { dot: true } : null;
  }

  // None while notifications are paused.
  // Through `get`: the count updates by `set`, which plain reads don't track
  get unreadMessagesCount() {
    const user = this.currentUser;
    return user && !user.isInDoNotDisturb()
      ? get(user, "new_personal_messages_notifications_count")
      : 0;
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

  get liveUrl() {
    const room = this.siteSettings.live_enabled && this.liveRooms?.rooms[0];
    return room ? getURL(`/live/r/${encodeURIComponent(room.slug)}`) : null;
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

  /**
   * Keeps the chat page the siderail's chat returns to.
   *
   * @param {string} path - Without the site's base path.
   */
  rememberChat(path) {
    this.lastChatUrl = getURL(path.split("?")[0]);
    this.keyValueStore.set({ key: LAST_CHAT_KEY, value: this.lastChatUrl });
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
