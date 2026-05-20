import { apiInitializer } from "discourse/lib/api";
import TopicBreadcrumb from "../components/topic-breadcrumb";

export default apiInitializer((api) => {
  api.modifyClass("service:header", {
    pluginId: "basic",
    get topicInfoVisible() {
      return false;
    },
  });
  api.renderInOutlet("above-main-container", TopicBreadcrumb);
});
