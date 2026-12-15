import DEmptyState from "discourse/ui-kit/d-empty-state";
import { i18n } from "discourse-i18n";

/**
 * @component DockLoadError
 * Says a column's list failed to load, with a way to try again.
 *
 * @param {() => void} onRetry
 */
const DockLoadError = <template>
  <DEmptyState
    @ctaAction={{@onRetry}}
    @ctaLabel={{i18n (themePrefix "dock_load_error.retry")}}
    @icon="triangle-exclamation"
    @identifier="dock-load-error"
    @title={{i18n (themePrefix "dock_load_error.title")}}
    class="dock-load-error"
  />
</template>;

export default DockLoadError;
