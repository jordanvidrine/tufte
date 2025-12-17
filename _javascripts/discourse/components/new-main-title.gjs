import ItemPostersCell from "discourse/components/topic-list/item/posters-cell";
import ItemTopicCell from "discourse/components/topic-list/item/topic-cell";

const NewMainTitle = <template>
  <div style={{@style}}>
    <ItemTopicCell @topic={{@topic}} />
    <ItemPostersCell @topic={{@topic}} />
  </div>
</template>;

export default NewMainTitle;
