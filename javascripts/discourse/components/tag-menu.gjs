import { trustHTML } from "@ember/template";
import DDropdownMenu from "discourse/ui-kit/d-dropdown-menu";

/**
 * @component TagMenu
 * Tags as the rows of a menu, for a DMenu's content.
 *
 * @param {string[]} tags - Rows from tagMenuRow (lib/tag-items).
 */
<template>
  <DDropdownMenu class="tag-menu" ...attributes as |dropdown|>
    {{#each @tags as |tag|}}
      <dropdown.item>{{trustHTML tag}}</dropdown.item>
    {{/each}}
  </DDropdownMenu>
</template>
