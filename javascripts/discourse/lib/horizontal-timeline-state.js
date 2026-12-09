import { tracked } from "@glimmer/tracking";
import { timelineDate } from "discourse/components/topic-timeline/container";

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value));
}

/**
 * Position state for the horizontal topic timeline, one instance per topic
 * visit. The line writes to it and both the line and the topic bar's readout
 * render from it, so they never disagree.
 */
export default class HorizontalTimelineState {
  /** 1-based index of the post at the current position. */
  @tracked current = 1;

  /** Date of the post at the current position, or null when unknown. */
  @tracked date = null;

  /** Continuous 0–1 position for the fill and the handle. */
  @tracked percentage = 0;

  @tracked dragging = false;
  @tracked focused = false;
  @tracked hovering = false;

  topic;

  /** 1-based index of the first unread post, fixed when the topic is entered. */
  #firstUnreadIndex = null;

  #unreadReached = tracked(false);

  /**
   * @param {Topic} topic
   * @param {number | null | undefined} enteredIndex - the topic controller's
   *   `enteredIndex` (1-based stream index the reader landed on)
   */
  constructor(topic, enteredIndex) {
    this.topic = topic;
    this.#firstUnreadIndex = this.#firstUnreadIndexAtEntry();

    const index = enteredIndex || this.#indexOfCurrentPost() || 1;
    this.setPosition(index, this.#percentFor(index));
  }

  /** Date formatted the way core's timeline scroller formats it. */
  get formattedDate() {
    return this.date ? timelineDate(this.date) : null;
  }

  /** Posts in the (possibly filtered) stream, as core's timeline counts them. */
  get total() {
    return Math.max(1, this.#postStream.filteredPostsCount || 0);
  }

  get showHandle() {
    return this.hovering || this.dragging || this.focused;
  }

  get showReadout() {
    return this.dragging || this.focused;
  }

  get showUnreadMarker() {
    return this.#firstUnreadIndex !== null && !this.#unreadReached.value;
  }

  get unreadPercentage() {
    return this.#firstUnreadIndex === null
      ? 0
      : this.#percentFor(this.#firstUnreadIndex);
  }

  get #postStream() {
    return this.topic.postStream;
  }

  /** The 1-based post index under a continuous 0–1 position. */
  indexFor(percentage) {
    return clamp(Math.floor(percentage * this.total) + 1, 1, this.total);
  }

  /** Previews a position during a drag without touching the unread marker. */
  previewPosition(index, percentage) {
    this.#apply(index, percentage);
  }

  setPosition(index, percentage) {
    this.#apply(index, percentage);

    if (
      this.#firstUnreadIndex !== null &&
      this.current >= this.#firstUnreadIndex
    ) {
      this.#unreadReached.value = true;
    }
  }

  #apply(index, percentage) {
    this.current = clamp(index, 1, this.total);
    this.percentage = clamp(percentage, 0, 1);
    this.date = this.#dateFor(this.current);
  }

  // Same lookup as core's timeline: the server's days-ago table first, then
  // the loaded post itself.
  #dateFor(index) {
    const postStream = this.#postStream;
    const daysAgo = postStream.closestDaysAgoFor(index);

    if (daysAgo === undefined) {
      const post = postStream.posts.find(
        (p) => p.id === postStream.stream[index - 1]
      );
      return post ? new Date(post.created_at) : null;
    }

    if (daysAgo === null) {
      return null;
    }

    const date = new Date();
    date.setDate(date.getDate() - daysAgo);
    return date;
  }

  // The topic controller advances the last-read values as the reader
  // scrolls, so they are read once, on entry.
  #firstUnreadIndexAtEntry() {
    const { topic } = this;
    const postStream = this.#postStream;
    const lastReadNumber = topic.last_read_post_number;

    // Nothing read yet: the reader lands on the first unread post already.
    if (!lastReadNumber) {
      return null;
    }

    let lastReadIndex;
    if (postStream.isMegaTopic) {
      lastReadIndex = lastReadNumber;
    } else {
      const streamIndex = postStream.stream.indexOf(topic.last_read_post_id);
      if (streamIndex === -1) {
        return null;
      }
      lastReadIndex = streamIndex + 1;
    }

    const firstUnread = lastReadIndex + 1;
    return firstUnread <= this.total ? firstUnread : null;
  }

  #indexOfCurrentPost() {
    const postStream = this.#postStream;
    const post = postStream.posts.find(
      (p) => p.post_number === this.topic.currentPost
    );
    return post ? postStream.progressIndexOfPost(post) : null;
  }

  // Maps a post index to 0–1 the way the topic controller's
  // `currentPostScrolled` does, so the fill matches what core reports.
  #percentFor(index) {
    return clamp((index - 1) / this.total, 0, 1);
  }
}
