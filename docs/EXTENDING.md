# Extending Auspex

Auspex has three layers:

1. **Catalog** — what exists: built-in modules (`shell/modules.json`),
   extensions (`~/.config/auspex/extensions/<id>/`) and widgets
   (`shell/widgets`, `~/.config/auspex/widgets`). Only manifests are read
   until a module is actually opened.
2. **Views** — what is shown: built-in default views in `shell/views/*.json`
   (`simple`, `balanced`, `complex`) plus user overrides and custom views in
   `~/.config/auspex/views.json`.
3. **Active view** — ordered module instances with per-instance `config` and
   per-view side-button targets (`leftTop`, `leftBottom`, `rightTop`,
   `rightBottom`, `bottom`).

Simple is the default view and ships with a handful of modules. Everything
else is added on demand from **Settings → Dynamic Island → Content**.

## CLI

    platform/modules list
    platform/modules add <module> [view]
    platform/modules remove <instance> [view]
    platform/modules toggle <module> [view]
    platform/modules move <instance> up|down [view]
    platform/modules configure <instance> '<json-object>' [view]
    platform/modules button <slot> <target> [view]
    platform/modules view create <id> <name>
    platform/modules view select <id>
    platform/modules view rename <id> <name>
    platform/modules view delete <id>
    platform/modules view reset <id>
    platform/modules preset simple|balanced|complex

Editing a built-in view stores a user copy in `views.json`; the shipped file
in `shell/views/` is never modified. Reset removes the override.

View JSON (`~/.config/auspex/views.json`):

```json
{
  "version": 1,
  "activeView": "simple",
  "views": {
    "mine": {
      "name": "My View",
      "description": "Custom view",
      "modules": [
        { "id": "music", "module": "music", "config": {} }
      ],
      "buttons": {
        "leftTop": "home",
        "leftBottom": "toggles",
        "rightTop": "settingsWindow",
        "rightBottom": "mixer",
        "bottom": "music"
      }
    }
  }
}
```

Instance ids are unique inside a view, so the same module can be added more
than once with different `config` values. Buttons may target `home`,
`settingsWindow`, or any catalog module id.

## Extensions

Folders under `~/.config/auspex/extensions/<id>/` are discovered
automatically. A manifest is optional but recommended:

```json
{
  "name": "My Module",
  "description": "What it does",
  "glyph": "★",
  "color": "#ff375f",
  "entryPoints": { "island": "Module.qml", "barWidget": "BarWidget.qml" },
  "requires": [],
  "requiresAny": []
}
```

- `Module.qml` (or `entryPoints.island`) is shown inside the island. The root
  item receives `ui`, `notifier`, `moduleId`, `moduleConfig` and
  `requestClose()`; set `implicitHeight` and let the host size the width.
- `BarWidget.qml` (or `entryPoints.barWidget`) is the captive bar widget
  loaded by `WidgetHost`; it receives `ui`, `notifier` and `bar`.
- `requires` / `requiresAny` gate the module on Feature ids.
- Extensions are trusted local QML running in the same process; only
  manifests are scanned until the module is added and opened.

Scaffold and add one:

    auspex ext new my-module "My Module"

This creates the folder, writes `manifest.json`, `Module.qml` and
`BarWidget.qml`, and appends the extension to the active view. Remove it with
`platform/modules remove ext:my-module`.

### Calendar source extensions

Calendar app integrations (Proton Calendar, Tutanota Calendar, any ICS feed)
are extensions, not built-in code. Add `"calendar": "Calendar.qml"` to
`entryPoints`; an extension with only a calendar entry is discovered without
appearing as an Island module:

```json
{
  "name": "Proton Calendar",
  "entryPoints": { "calendar": "Calendar.qml" }
}
```

`Calendar.qml` is trusted local QML and exposes:

- `property var events` — array of `{ id, summary, start, end, allday,
  description, location, reminder }`; assign a new array whenever it changes.
- optional `function refresh()` — called when the source loads or reloads.
- optional `property string moduleId`, `extensionDir`, `platformDir` — filled
  by the shell before `refresh()`; use `extensionDir` for the extension's own
  config/cache files.

The core `Calendar` singleton merges base events from `platform/calendar`
(local events + `*.ics` directories) with every extension's events, sorts
them and feeds the Calendar page. Calendar sources are loaded only while the
`notchCalendar` Feature is installed. `templates/calendar-extension` is a
working ICS feed template using `config.json` with `{"url": "..."}`; copy it
to `~/.config/auspex/extensions/<id>/`. Use
`platform/calendar parse <dir>` to parse fetched ICS files without touching
the user's calendar dirs.

## Widgets

- Built-in bar widgets: `shell/widgets/*.qml`
- User widgets: `~/.config/auspex/widgets/*.qml`

They appear in the catalog as `widget:<Name>` and can be added to any view
like any other module.

### Agent source extensions

Coding-agent providers plug into the AI Agents page the same way calendar apps
plug into Calendar. Add `"agents": "Agents.qml"` to `entryPoints`; an
extension with only an agents entry is discovered without appearing as an
Island module:

```json
{
  "name": "My Provider",
  "entryPoints": { "agents": "Agents.qml" }
}
```

`Agents.qml` is trusted local QML and exposes:

- `property var agents` — array of
  `{ key, id, name, status, project, prompt, action, model, color, activity,
  summary, files, started, elapsed, cwd, sandbox }`; assign a new array
  whenever it changes. `key` must be stable across refreshes; `status` is one
  of `working`, `running`, `attention`, `idle`, `done`.
- optional `function refresh()` — called when the source loads or refreshes.
- optional `function reply(key, text)` — deliver a reply from the Island.
- optional `function interrupt(key)` — stop/cancel the agent.
- optional `property string moduleId`, `extensionDir`, `platformDir` — filled
  by the shell before `refresh()`.

The `AgentSources` singleton merges base sessions from `platform/agents` with
every agent source, sorts by status, normalizes fields and routes `reply` /
`interrupt` back to the source that owns the agent (base sessions fall back to
`platform/agents reply|interrupt`). Sources load only while `notchAgents` is
installed. `templates/agents-extension` is a copyable starting point.
