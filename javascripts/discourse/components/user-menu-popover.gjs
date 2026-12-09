import UserMenu from "discourse/components/user-menu/menu";

/**
 * @component UserMenuPopover
 * Core's user menu, opened from the user panel's bell. Its profile tab is
 * behind the user's name instead (profile-menu-popover.gjs).
 */
const UserMenuPopover = <template>
  <div class="sidebar-user-menu">
    <UserMenu @closeUserMenu={{@close}} />
  </div>
</template>;

export default UserMenuPopover;
