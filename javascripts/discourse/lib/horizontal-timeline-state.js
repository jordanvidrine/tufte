import { tracked } from "@glimmer/tracking";
import { timelineDate } from "discourse/components/topic-timeline/container";

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value));
}

/**
 * Shared position state for the horizontal topic timeline.
 *
 * One instance per topic visit. The timeline line writes to it (scroll, drag,
 * keyboard) and both the line and the breadcrumb's readout render from it, so
 * the handle and the "N / M · date" readout can never disagree.
 */
export default class HorizontalTimelineState {
  /** 1-based index of the post at the current position (readout, aria-valuenow). */
  @tracked current = 1;

  /** Continuous 0–1 position for the fill and the handle. */
  @tracked percentage = 0;

  /** Date of the post at the current position, or null when unknown. */
  @tracked date = null;

  @tracked hovering = false;
  @tracked dragging = false;
  @tracked focused = false;

  /** Set once the reader reaches the first unread post; never reset during the visit. */
  @tracked unreadReached = false;

  /** 1-based index of the first unread post, fixed when the topic is entered. */
  firstUnreadIndex = null;

  /**
   * @param {Topic} topic - the topic model
   * @param {number | null | undefined} enteredIndex - the topic controller's
   *   `enteredIndex` (1-based stream index the reader landed on)
   */
  constructor(topic, enteredIndex) {
    this.topic = topic;
    this.firstUnreadIndex = this.#firstUnreadIndexAtEntry();

    const index = enteredIndex || this.#indexOfCurrentPost() || 1;
    this.setPosition(index, this.percentFor(index));
  }

  get postStream() {
    return this.topic.postStream;
  }

  /** Total posts in the (possibly filtered) stream, same source as core's timeline. */
  get total() {
    return Math.max(1, this.postStream.filteredPostsCount || 0);
  }

  get showHandle() {
    return this.hovering || this.dragging || this.focused;
  }

  get showReadout() {
    return this.dragging || this.focused;
  }

  get showUnreadMarker() {
    return this.firstUnreadIndex !== null && !this.unreadReached;
  }

  /** 0–1 position of the unread marker. */
  get unreadPercentage() {
    return this.firstUnreadIndex === null
      ? 0
      : this.percentFor(this.firstUnreadIndex);
  }

  /** Date formatted the way core's timeline scroller formats it. */
  get formattedDate() {
    return this.date ? timelineDate(this.date) : null;
  }

  /**
   * Position of the top of a 1-based post index. Mirrors how the topic
   * controller's `currentPostScrolled` maps (post index + progress within the
   * post) to 0–1, so the fill lines up with what core reports while scrolling.
   */
  percentFor(index) {
    return clamp((index - 1) / this.total, 0, 1);
  }

  /** The 1-based post index under a continuous 0–1 position. */
  indexFor(percentage) {
    return clamp(Math.floor(percentage * this.total) + 1, 1, this.total);
  }

  /** Moves the position as the reader scrolls (or lands after a jump). */
  setPosition(index, percentage) {
    this.#apply(index, percentage);

    if (
      this.firstUnreadIndex !== null &&
      this.current >= this.firstUnreadIndex
    ) {
      this.unreadReached = true;
    }
  }

  /** Previews a position during a drag without touching the unread marker. */
  previewPosition(index, percentage) {
    this.#apply(index, percentage);
  }

  #apply(index, percentage) {
    this.current = clamp(index, 1, this.total);
    this.percentage = clamp(percentage, 0, 1);
    this.date = this.#dateFor(this.current);
  }

  // Same lookup core's timeline container uses: the server-provided timeline
  // lookup table first, then the loaded post itself.
  #dateFor(index) {
    const postStream = this.postStream;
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

  #indexOfCurrentPost() {
    const postStream = this.postStream;
    const post = postStream.posts.find(
      (p) => p.post_number === this.topic.currentPost
    );
    return post ? postStream.progressIndexOfPost(post) : null;
  }

  // The post right after `last_read_post_number`, from the values the topic
  // was opened with. The topic controller advances those values as the reader
  // scrolls, so they are captured here once and never re-read.
  #firstUnreadIndexAtEntry() {
    const { topic, postStream } = this;
    const lastReadNumber = topic.last_read_post_number;

    // Nothing read yet: the reader lands on the first post, which is also the
    // first unread one, so there is nothing to point at.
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
}
