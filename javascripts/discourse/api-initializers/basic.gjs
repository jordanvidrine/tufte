import { apiInitializer } from "discourse/lib/api";
import TopicBreadcrumb from "../components/topic-breadcrumb";

export default apiInitializer((api) => {
  // Hide the default topic info in header
  api.modifyClass("service:header", {
    pluginId: "basic",
    get topicInfoVisible() {
      return false;
    },
  });

  // Render our custom breadcrumb bar as direct child of #main-outlet
  api.renderInOutlet("above-main-container", TopicBreadcrumb);
});
