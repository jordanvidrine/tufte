# Tufte

A Discourse theme that lays the forum out as an app: the sidebar and the
content are cards in a frame, with rails of places and tools along its
edges, and a column beside the content for whatever you're working on.

## What it changes

- **The frame.** On wide desktop the header gives way to cards: the sidebar,
  the content and a column beside it. Gutters between them resize the
  sidebar and the column.
- **The siderail** along the start edge holds the forum's places: home, chat,
  live rooms, the AI bot, messages and admin. Live rooms opens the first
  room available to you, and the sidebar lists the rooms only there.
- **The dock rail** along the end edge holds tools that open in the column.
  It starts with notifications, and the button at its foot picks others: a new
  topic, drafts, chat, bookmarks, assigned topics and boards. A draft being
  written shows there either way. One card holds the column at a time.
- **A topic beside its list.** Opening a topic from a list keeps the list
  beside it, and the list follows what you read. Going to chat from there
  opens chat in the list's place, and the topic stays.
- **The topic bar** names the topic and its category, carries its actions,
  edits its title, category and tags, and draws a timeline along its edge
  in place of core's.
- **Lists** show compact rows, with a bar of filters for categories, tags and
  views.
- **A Christmas tree** at the siderail's foot, for the season: wrapping
  paper, string lights, and a fire with a radio beside it.

## Supported setup

The frame, the rails and the column need wide desktop with sidebar
navigation (`navigation_menu` set to `sidebar`). On mobile, a narrow window
or dropdown navigation, the theme keeps core's layout and styles it.

Each optional plugin adds its place or tool when it's installed and the user
can use it: chat, Discourse AI (the AI bot), Discourse Assign and Discourse
Boards. The theme installs the Lucide icons component for its icons.

## Saved in the browser

Per browser, through core's key-value store:

| Key                        | What it keeps                            |
| -------------------------- | ---------------------------------------- |
| `tufte_sidebar_width`      | The sidebar's width                      |
| `tufte_dock_column_width`  | The column's width                       |
| `tufte_dock_rail_tools`    | The tools added to the dock rail         |
| `tufte_composer_docked`    | Whether the composer opens in the column |
| `tufte_topic_split`        | Whether a topic opens beside its list    |
| `tufte_siderail_last_chat` | The chat channel to return to            |
| `tufte_page_bar_names`     | Names of sidebar pages, for the page bar |
| `tufte_look`               | Whether Christmas mode is on             |
| `tufte_hearth_muted`       | Whether the fire is silent               |

## How it's built

- **Dock manager** (`services/dock-manager.js`) decides which card holds the
  column and what happens to the others when one docks. Each card has its
  own service: `composer-dock`, `chat-dock` and `activity-dock`.
- **Providers** load what the activity column shows, one service each:
  `dock-bookmarks`, `dock-drafts`, `dock-assigns` and `dock-boards`.
- **Adapters** keep optional plugins at arm's length. `lib/boards-plugin.js`
  resolves the boards plugin's modules together, or nothing.
- **The topic beside its list** is `services/topic-split.js`, with the list's
  state in `services/topics-column.js`.
- **Christmas** is `components/christmas.gjs`, switched on and off by
  `services/look.js`. Its fire is `components/hearth.gjs`, drawn by
  `lib/hearth-scene.js` and heard through `lib/fire-sound.js`. The radio beside
  it (`lib/radio.js`) plays carols out of copyright, or an audio file dropped
  on it, which stays in the browser (IndexedDB, `tufte-radio`).
- Layout custom properties are listed atop `stylesheets/app-frame.scss`, by
  the file that sets them.

## Development

```sh
pnpm install
discourse_theme watch .
```

Tests: QUnit in `test/`, run with core's `bin/qunit --theme-id <id>`;
system specs in `spec/system/`, run with `discourse_theme rspec spec/system`.
