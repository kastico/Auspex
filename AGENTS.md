# AGENTS.md

Instructions for agents working in the **Auspex** repository.

## What Auspex is

Auspex is a standalone desktop shell for **Hyprland first** (Tier 1), built
with **Quickshell and Qt Quick/QML (Qt 6)**: a top bar, a dynamic island, a
command bar, a settings window and a catalog of installable tools. It is a
medium - it should help a developer or artist with their craft - so it must be
easy to edit, easy to extend and pleasant to live in every day.

- License: **GPL-3.0-or-later** (`docs/adr/0005-gpl-3.md`).
- Clean-room: the reference macOS menu-bar suite is a behaviour and visual
  reference only. Never copy its source, assets, icons or strings. Do not put
  its name in repository files, README or UI copy (`docs/adr/0001`).
- Standalone: no coupling to Numen. Own config under `~/.config/auspex/`, own
  layer-shell surfaces.

## First principle: no surprise commits

The owner tests every change before it is committed.

1. Implement locally. Do **not** run `git commit` or `git push`.
2. Run the tests and verify the live running app.
3. Report a numbered **list of functionalities** changed, what files it
   touches, known limits and how to test each item.
4. Wait for explicit owner approval.
5. Only after approval: commit focused work and push to `origin main`, then
   report the commit hash.

Do not commit unrelated work. If the owner has local edits, leave them alone.
Never rewrite history without explicit permission.

## Project map

    parked/              UI pages and manifest for modules taken out of the
                         shell; see parked/README.md before restoring one.
    platform/            executable adapters (Python 3 / shell). UI never calls
                         compositor or system tools directly (ADR 0002).
    shell/               Quickshell process, QML, tokens and catalogues.
      shell.qml          root: bar windows, windows, IPC handlers.
      Island.qml         top-center compact pill / expanded panel / side buttons.
      island/            island pages, Gallery, Mixer, Monitor, Settings, ModulePage.
      FeatureHub.qml     settings window content (sidebar, features, pages).
      SettingsWindow.qml overlay settings panel window.
      Modules.qml        singleton for catalog + views + active view state.
      Features.qml       singleton for installable Features state.
      modules.json       built-in module catalog (manifest data only).
      features.json      Feature catalog, defaults and presets.
      views/             built-in views: simple.json, balanced.json, complex.json.
      tokens.json        default visual tokens.
      widgets/           built-in bar widgets.
      assets/            icons and shell assets.
    templates/extension/ scaffold copied by `auspex ext new`.
    tests/               stdlib unittest contract tests; run `./tests/run.sh`.
    docs/adr/            architecture decisions. Record a rule in an ADR after
                         repeating a mistake more than twice.
    docs/UI_UX.md        layout, form, control and list rules; read before QML UI work.
    docs/EXTENDING.md    extension manifest, Module.qml API and modules CLI.
    docs/LIMITATIONS.md  known gaps and environment constraints.
    GLOSSARY.md          domain vocabulary (Feature, Capability, Module, View,
                         Extension, Island, ...).
    install.sh           installer, `--autostart`, `setup-input`, bindings.

## Architecture rules

### Layers

- **UI**: Qt Quick/QML only. No other UI toolkit.
- **Adapters**: `platform/<tool>` scripts speak to Hyprland, Sway/Niri, audio,
  capture, package managers, etc. All are distro-agnostic; package-manager
  branches (pacman/apt/dnf) belong behind adapters (`platform/access`,
  `platform/packages`, `platform/updates`, ...).
- **Features** (`shell/features.json`, `Features.qml`): installable/removable
  capabilities. Uninstalled Features disappear from UI and stop loading
  (`Features.isInstalled(id)`). Defaults are intentionally small; presets add
  more (`docs/adr/0003`, `0009`).
- **Modules and views** (`docs/EXTENDING.md`):
  - *Catalog*: built-ins (`shell/modules.json`), extensions
    (`~/.config/auspex/extensions/<id>/manifest.json`) and widgets
    (`shell/widgets`, `~/.config/auspex/widgets`). Scan manifests only; do
    not load QML or start processes for modules that are not opened.
  - *Views*: built-in defaults in `shell/views/*.json` plus user overrides and
    custom views in `~/.config/auspex/views.json`. A view is an ordered list
    of module instances (`{id, module, config}`) and side-button targets
    (`leftTop`, `leftBottom`, `rightTop`, `rightBottom`, `bottom`).
  - *Active view*: Island gallery, side buttons and Tools use only the active
    view's available instances. Simple is the default view and must stay
    small; never make "all modules" the default.
  - Editing a built-in view materializes a user copy; shipped view files are
    immutable. `platform/modules` owns reads/writes to `views.json`.
  - Extensions are **trusted local QML** in the same process. Validate ids
    (`[a-z0-9][a-z0-9._-]*`), reject absolute or `..` entry paths, never
    auto-execute anything from a manifest, and document the trust boundary.
- **One host path**: built-in pages, extension `Module.qml` and widgets all
  open through the same target resolution (`Island.openTarget`) and
  `ModulePage.qml` / `ExtensionPage.qml`. Extension modules receive `ui`,
  `notifier`, `moduleId`, `moduleConfig`, `requestClose()`.

### Parked modules

The shell is deliberately small: only the modules listed under "What is still
active" in `parked/README.md` are wired. Everything else lives in `parked/`
with a full record (catalog entry, Features, Island wiring) in
`parked/manifest.json`.

- Restore one module per change, following `parked/README.md`.
- Never park a shared helper (`EqBars.qml`, `IslandToggle.qml`,
  `widgetMeta.js`, ...) while a kept page uses it.
- Dead-code cleanup: keep dormant support referenced by
  `parked/manifest.json` restore snippets and backend adapters; delete only
  code that neither the kept shell nor a restore snippet references.
- `platform/` adapters stay until a module is parked for good; they are inert
  without their Feature.
- Weather is not implemented yet; build it fresh when asked.

### Configuration

All user state lives under `~/.config/auspex/` (`ADR 0004`):
`tokens.json` (visual overrides), `features.json`, `views.json`,
`input.json`/`input-state.json`, per-feature JSON files, `scratchpad/`,
`scripts/`, `extensions/`, `widgets/`, `hyprland-binds.lua`.
Use atomic writes (temp file + `os.replace`) from adapters and `XDG_CONFIG_HOME`
in tests. Never write secrets into the repo.

### Platform

- Stay distro-agnostic; Arch/CachyOS is the reference implementation, apt/dnf
  branches must keep working.
- No hardcoded Omarchy/hardcoded `/home/...` paths; use XDG paths,
  `Quickshell.shellPath()` and `Quickshell.env()`.
- Use XDG desktop portals / layer-shell via Quickshell; no new runtime
  dependencies just for UI.
- Hyprland Lua config: `hyprctl eval 'hl.config(...)'`, `hl.bind(...)`,
  `hl.dsp.*`; persist binds in `~/.config/auspex/hyprland-binds.lua`.

### QML rules learned here

- `ToplevelManager` is a singleton; never instantiate it.
- Never shadow `data`, `target`, `greetings` on QML items; rename props.
- `Connections` cannot resolve dynamic singleton signals directly: bind a
  `readonly property int` revision and use `onXChanged`.
- Keep `Loader`s lazy (`active:` only while needed); tile/gallery metadata is
  rendered without loading page QML.
- Use `Region` masks for layer-shell input; avoid complex sub-region masks
  when a single bounding rectangle works.
- Keep `contentHeight` / implicitHeight consistent on pages; `Island` sizes
  the panel from page height.
- Single icon glyphs use `Glyph` (`shell/Glyph.qml`) so the ink bounds are
  centred; never centre symbol/Nerd-font glyphs with plain `Text` +
  `anchors.centerIn` (ADR 0011).
- Check QML startup for `ERROR|WARN scene|ReferenceError|TypeError|Unable`.

## Visual direction

- Dark neutral surfaces, cards, controls and a single accent, driven by
  `shell/tokens.json` (Noto Sans UI font by default; all overridable). Default
  in-repo tokens are neutral dark + blue accent; user `tokens.json` overrides.
- Linux chrome only: **no macOS traffic lights**; plain header with a single
  round close button.
- Dynamic Island: compact pill at top center; expanded panel is a rounded
  card attached flush to the top edge by default (`attachTop`), with floating
  side buttons and a bottom music circle. Compact pill is rounded.
- Settings: ordered sidebar with search, section labels, blue
  selection, segmented tabs, rounded content cards and blue toggles.
- Keep layouts compact; label casing is Title Case for rows/buttons and
  uppercase for section headers.
- All pages must remain readable at the island width (`~480-540px`) and in
  the wider settings window.

## Verification

Run before reporting:

    ./tests/run.sh                       # all adapter/QML contract tests
    timeout 8 qs -p ./shell --no-color 2>&1 | grep -E 'ERROR|WARN scene|ReferenceError|TypeError|Unable'

Launch/restart the live shell (only kill Auspex's `qs`, never Numen's):

    for pid in $(ps -eo pid,args | grep 'qs -p /home/kastico/Projects/Auspex/shell' \
      | grep -v grep | awk '{print $1}'); do kill $pid 2>/dev/null; done
    nohup "$HOME/.local/bin/auspex" --no-color >/tmp/auspex-run.log 2>&1 & disown

IPC for checks:

    qs -p ./shell ipc call auspex open|close|page <id>
    qs -p ./shell ipc call auspex settingsPage island|mixer|""
    qs -p ./shell ipc call auspex settings | command | scratchpad | ...

Screenshots: `grim -g "x,y WxH" /tmp/foo.png`; check the image. Clean up
orphaned watcher processes after tests. Verify on the running session before
claiming something works.

Tests use stdlib `unittest`, fake commands on `PATH`, and temp
`XDG_CONFIG_HOME`; never depend on the live user config or installed binaries.
When adding a CLI adapter, add a contract test.

## Working with the owner

- Show what changed, why, what it touches and how to test it. Keep reports
  compact and concrete.
- Explain reasoning when making a decision; say what was learned.
- Ask before big design deviations; small obvious fixes are fine.
- Every new domain term goes in `GLOSSARY.md`. Repeated mistakes become ADRs.
- Never cut validation at trust boundaries, error handling that prevents data
  loss, security, accessibility or calibration real hardware needs.
- Feature catalog defaults: keep them small and explicit; a simple install
  must not start heavy background work.
