import Component from "@glimmer/component";
import { registerDestructor } from "@ember/destroyable";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { htmlSafe } from "@ember/template";
import { modifier } from "ember-modifier";
import { bind } from "discourse/lib/decorators";
import DiscourseURL from "discourse/lib/url";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dPointerDrag from "discourse/ui-kit/modifiers/d-pointer-drag";
import { i18n } from "discourse-i18n";

/**
 * @component HorizontalTimeline
 * A thin horizontal progress line that replaces core's vertical topic timeline
 * on desktop. It sits on the bottom edge of the sticky breadcrumb bar.
 *
 * Position comes from the same `topic:current-post-scrolled` event core's
 * timeline listens to. Jumps go through the topic controller's `jumpToIndex`
 * and `jumpEnd`, exactly like the vertical scrubber. While dragging the line
 * only previews the target; the jump happens on release, because the target
 * post may not be loaded yet.
 *
 * @param {HorizontalTimelineState} state - shared position state
 * @param {Function} jumpToIndex - topic controller action
 * @param {Function} jumpEnd - topic controller action
 */
export default class HorizontalTimeline extends Component {
  @service appEvents;

  /** @type {HTMLElement | null} */
  trackElement = null;

  registerTrack = modifier((element) => {
    this.trackElement = element;
    return () => (this.trackElement = null);
  });

  constructor() {
    super(...arguments);
    this.appEvents.on("topic:current-post-scrolled", this.postScrolled);

    registerDestructor(this, () => {
      this.appEvents.off("topic:current-post-scrolled", this.postScrolled);
    });
  }

  get state() {
    return this.args.state;
  }

  get style() {
    const { percentage, unreadPercentage } = this.state;
    return htmlSafe(
      `--horizontal-timeline-percent: ${percentage}; --horizontal-timeline-unread: ${unreadPercentage};`
    );
  }

  get valueText() {
    const { current, total, formattedDate } = this.state;
    const key = formattedDate ? "value_text" : "value_text_no_date";
    return i18n(themePrefix(`horizontal_timeline.${key}`), {
      current,
      total,
      date: formattedDate,
    });
  }

  @bind
  postScrolled(event) {
    // The preview under the pointer wins while a drag is in progress.
    if (this.state.dragging) {
      return;
    }
    this.state.setPosition(event.postIndex, event.percent);
  }

  /** 0–1 position of a pointer event along the track. */
  percentageAt(event) {
    const rect = this.trackElement.getBoundingClientRect();
    if (rect.width <= 0) {
      return 0;
    }
    const percentage = (event.clientX - rect.left) / rect.width;
    return Math.max(0, Math.min(1, percentage));
  }

  preview(event) {
    const percentage = this.percentageAt(event);
    this.state.previewPosition(this.state.indexFor(percentage), percentage);
  }

  @bind
  onDragStart(event) {
    this.state.dragging = true;
    this.preview(event);
  }

  @bind
  onDrag(event) {
    this.preview(event);
  }

  @bind
  onDragEnd(event) {
    this.preview(event);
    this.state.dragging = false;
    this.commit();
  }

  // Like core's scrubber: a release at the very end goes to the bottom of the
  // last post, anything else goes to the top of the post under the handle.
  commit() {
    if (this.state.percentage >= 1) {
      this.args.jumpEnd();
    } else {
      this.args.jumpToIndex(this.state.current);
    }
  }

  /** Post number for a 1-based stream index, when that post is loaded. */
  loadedPostNumberFor(index) {
    const postStream = this.state.topic.postStream;
    const post = postStream.isMegaTopic
      ? postStream.posts.find((p) => p.post_number === index)
      : postStream.findLoadedPost(postStream.stream[index - 1]);
    return post?.post_number;
  }

  // Keyboard steps scroll directly when the target post is rendered. The
  // controller's jump actions route through `post:highlight`, and core then
  // moves focus into the post body, which would take the keyboard off the
  // line after a single key press. Posts that are not loaded yet still go
  // through the controller, which fetches them first.
  stepTo(index, { jumpEnd = false } = {}) {
    const postNumber = this.loadedPostNumberFor(index);

    if (postNumber && document.getElementById(`post_${postNumber}`)) {
      DiscourseURL.jumpToPost(postNumber, { skipIfOnScreen: false, jumpEnd });
    } else if (jumpEnd) {
      this.args.jumpEnd();
    } else {
      this.args.jumpToIndex(index);
    }
  }

  @action
  onKeyDown(event) {
    const { current, total } = this.state;

    switch (event.key) {
      case "ArrowLeft":
      case "ArrowUp":
        event.preventDefault();
        this.stepTo(Math.max(1, current - 1));
        break;
      case "ArrowRight":
      case "ArrowDown":
        event.preventDefault();
        this.stepTo(Math.min(total, current + 1));
        break;
      case "Home":
        event.preventDefault();
        this.stepTo(1);
        break;
      case "End":
        event.preventDefault();
        this.stepTo(total, { jumpEnd: true });
        break;
    }
  }

  @action
  setHovering(value) {
    this.state.hovering = value;
  }

  @action
  setFocused(value) {
    this.state.focused = value;
  }

  <template>
    <div
      class={{dConcatClass
        "horizontal-timeline"
        (if this.state.dragging "--dragging")
        (if this.state.showHandle "--active")
      }}
      style={{this.style}}
      role="slider"
      tabindex="0"
      aria-label={{i18n (themePrefix "horizontal_timeline.label")}}
      aria-valuemin="1"
      aria-valuemax={{this.state.total}}
      aria-valuenow={{this.state.current}}
      aria-valuetext={{this.valueText}}
      {{this.registerTrack}}
      {{dPointerDrag
        onDragStart=this.onDragStart
        onDrag=this.onDrag
        onDragEnd=this.onDragEnd
        cancelCommits=true
      }}
      {{on "pointerenter" (fn this.setHovering true)}}
      {{on "pointerleave" (fn this.setHovering false)}}
      {{on "focus" (fn this.setFocused true)}}
      {{on "blur" (fn this.setFocused false)}}
      {{on "keydown" this.onKeyDown}}
    >
      <div class="horizontal-timeline__hit-area"></div>
      <div class="horizontal-timeline__fill"></div>

      {{#if this.state.showUnreadMarker}}
        <div class="horizontal-timeline__unread"></div>
      {{/if}}

      {{#if this.state.showHandle}}
        <div class="horizontal-timeline__handle"></div>
      {{/if}}
    </div>
  </template>
}
