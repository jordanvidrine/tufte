import { action } from "@ember/object";
import Category from "discourse/models/category";
import CategoryDrop, {
  ALL_CATEGORIES_ID,
  NO_CATEGORIES_ID,
} from "discourse/select-kit/components/category-drop";
import TagDrop, {
  ALL_TAGS_ID,
  NO_TAG_ID,
  NONE_TAG,
} from "discourse/select-kit/components/tag-drop";

/**
 * Core's category picker, handing the choice to `onPick(category,
 * noSubcategories)` instead of going to that category's list.
 */
export class CategoryPickDrop extends CategoryDrop {
  @action
  onChange(categoryId) {
    const category =
      categoryId === ALL_CATEGORIES_ID || categoryId === NO_CATEGORIES_ID
        ? this.selectKit.options.parentCategory
        : Category.findById(parseInt(categoryId, 10));
    this.onPick(category, categoryId === NO_CATEGORIES_ID);
  }
}

/**
 * Core's tag picker, handing the choice to `onPick(tag)` instead of going to
 * that tag's list: a tag, "none" for untagged, or null for any.
 */
export class TagPickDrop extends TagDrop {
  @action
  onChange(value, tag) {
    if (value === NO_TAG_ID) {
      this.onPick(NONE_TAG);
    } else if (value === ALL_TAGS_ID) {
      this.onPick(null);
    } else {
      this.onPick(tag?.targetTag ?? tag);
    }
  }
}
