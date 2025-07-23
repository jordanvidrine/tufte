import Component from "@glimmer/component";
import ItemPostersCell from "discourse/components/topic-list/item/posters-cell";
import ItemTopicCell from "discourse/components/topic-list/item/topic-cell";
import icon from "discourse/helpers/d-icon";
import { i18n } from "discourse-i18n";

// eslint-disable-next-line ember/no-empty-glimmer-component-classes
export default class NewMainTitle extends Component {
  <template>
    <div style={{@style}}>
      <ItemTopicCell @topic={{@topic}} />
      <ItemPostersCell @topic={{@topic}} />
    </div>
  </template>
}
