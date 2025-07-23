import { withPluginApi } from "discourse/lib/plugin-api";
import NewMainTitle from "../components/new-main-title";

const MainTitleColumn = <template>
  <td class="new-main-title-data topic-list-data">
    <NewMainTitle
      @topic={{@topic}}
      @style="--d-topic-list-data-padding-x: 0; --d-topic-list-data-padding-y: 0; --space-1: 0; display: flex; flex-direction: column; gap: var(--space-2)"
    />
  </td>
</template>;

export default {
  name: "topic-list-customizations",

  initialize() {
    withPluginApi("1.39.0", (api) => {
      api.registerValueTransformer(
        "topic-list-columns",
        ({ value: columns }) => {
          columns.replace("topic", {
            item: MainTitleColumn,
          });
          columns.delete("posters");
          return columns;
        }
      );
    });
  },
};
