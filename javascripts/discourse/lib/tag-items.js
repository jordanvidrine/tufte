import { iconHTML } from "discourse/lib/icon-library";
import renderTags from "discourse/lib/render-tags";

/**
 * A topic's tags as core renders them, one element per tag, so each can
 * stand on its own. Plugins' items (addTagsHtmlCallback) are among them.
 *
 * @param {object} topic - A topic, or anything core's renderer takes.
 * @param {object} [params] - Core's renderer's options.
 * @returns {Element[]}
 */
export default function tagItems(topic, params) {
  const list = document.createElement("template");
  list.innerHTML = renderTags(topic, params) ?? "";
  return [...list.content.querySelectorAll(".discourse-tag")];
}

/**
 * A tag as a row of a tag menu (TagMenu): led by the tag icon unless a
 * plugin's item brings its own, so the names line up.
 *
 * @param {Element} tag - One of tagItems'.
 * @returns {string}
 */
export function tagMenuRow(tag) {
  const row = tag.cloneNode(true);
  if (!row.querySelector(".d-icon")) {
    row.insertAdjacentHTML("afterbegin", iconHTML("tag"));
  }
  return row.outerHTML;
}
