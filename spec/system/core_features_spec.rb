# frozen_string_literal: true

# Parts of the core features examples can be skipped like so:
#   it_behaves_like "having working core features", skip_examples: %i[login likes]
#
# List of keywords for skipping examples:
# login, likes, profile, topics, topics:read, topics:reply, topics:create,
# search, search:quick_search, search:full_page
#
# For more details, see https://meta.discourse.org/t/-/361381
RSpec.describe "Core features", type: :system do
  before { upload_theme_or_component }

  # On wide desktop the app frame hides core's header. Its logo, login button,
  # user menu and search move to the sidebar and the list and topic bars.
  it_behaves_like "having working core features",
                  skip_examples: %i[login profile topics:read search:quick_search]
end
