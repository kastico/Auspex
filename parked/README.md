# Parked modules

This folder keeps the modules that were taken out of the running shell so the
project stays small and every remaining module can be perfected one at a time.
Nothing here is loaded, started or shown. The code is kept, not deleted.

## What is still active

Kept in `shell/` after the declutter:

- **Now Playing** (`music`)
- **Volume Mixer** (`mixer`)
- **AI Agents** (`agents`)
- **Calendar** (`calendar`)
- **Notifications** (`notifications`)
- **Timer** (`timer`)
- **Quick Toggles** (`toggles`)
- **Island Layout** (`settings`)
- **Tools** (`tools`)
- Core tool windows: command bar, scratchpad, quick launcher, radial menu,
  cleaning mode, window switcher, displays.

**Weather** was on the keep list but does not exist in the repository yet. It
is not parked - it is a module to build from scratch. See the note below.

## What is parked

23 island modules, 54 Features. `manifest.json` has the
full original catalog entry, Feature definitions and Island wiring for each
one, so restoring is a merge, not a rewrite.

| Module | id | Page file | Features |
| --- | --- | --- | --- |
| Downloads | `downloads` | `DownloadsPage.qml` | notchDownloads |
| Companion | `companion` | `CompanionPage.qml` | notchMascot |
| Up Next | `queue` | `QueuePage.qml` | notchQueue |
| Accessories | `accessories` | `AccessoriesPage.qml` | notchAccessories |
| Watch | `watch` | `WatchPage.qml` | notchWatch |
| Capture | `capture` | `CapturePage.qml` | cameraPreview, colorPicker, screenOCR, screenRecorder, screenshot |
| Keep Awake | `caffeine` | `CaffeinePage.qml` | keepAwake |
| Night Light | `nightlight` | `NightLightPage.qml` | nightLight |
| System Monitor | `monitor` | `MonitorPage.qml` | connectedDevices, fanControl, monitorCPU, monitorDisk, monitorGPU, monitorMemory, monitorNetwork, monitorPower |
| Clipboard | `clipboard` | `ClipboardPage.qml` | clipboardHistory, pastePlain, urlCleaner |
| Shelf | `shelf` | `ShelfPage.qml` | shelf |
| Processes | `processes` | `ProcessesPage.qml` | killProcess |
| Ports | `ports` | `PortsPage.qml` | portManager |
| Cleaner | `cleaner` | `CleanerPage.qml` | cleaner |
| Updates | `updates` | `UpdatesPage.qml` | appUpdates |
| Wallpaper | `wallpaper` | `WallpaperPage.qml` | wallpaper |
| Packages | `packages` | `PackagesPage.qml` | packages |
| Open Apps | `apps` | `QuitAppsPage.qml` | quitApps |
| Media Tools | `media` | `MediaPage.qml` | mediaTools |
| Uninstaller | `uninstaller` | `UninstallerPage.qml` | uninstaller |
| Window Layout | `layout` | `LayoutPage.qml` | windowLayout, windowMaximizer |
| Auto Quit | `autoquit` | `AutoQuitPage.qml` | autoQuit |
| Input | `input` | `InputPage.qml` | focusFollowsMouse, keyboardDebounce, linearScroll, middleClick, mouseAcceleration, mouseButtonShortcuts, mouseClickDebounce, mouseNavigation, quitWindowProtection, scrollHorizontal, scrollInverter, scrollSpeed, scrollZoom, smoothScroll, superKey, textSnippets |

Features that do not belong to a single parked module (monitor, input, capture,
window and system capabilities):

- `brightness` - Displays
- `bluetoothSleep` - Bluetooth on sleep

## Backend adapters

The `platform/` adapters are **not** moved. They are shared between modules
(for example `platform/audio` feeds both Now Playing and the Mixer), the shell
only starts them when their Feature is installed, and the adapter contract
tests keep running. With the Feature parked they are inert. Move an adapter
into this folder only when a module is parked for good.

## Restoring one module

1. Read its entry in `manifest.json`.
2. Move the page file back: `parked/island/<Page>.qml` -> `shell/island/`.
3. Merge the `module` object into `shell/modules.json`.
4. Add its `features` to `shell/features.json` (re-create a group if needed)
   and remove them from the `features` list in `manifest.json`.
5. Paste the `island.loader`, `island.component`, `island.titleCase` and
   `island.heightCase` snippets back into `shell/Island.qml`.
6. Add a `shell/pages.js` entry if it should appear in the Command Bar, and
   add it to a view in `shell/views/` (or run `platform/modules add <id>`).
7. Run `./tests/run.sh`, then a `qs -p ./shell` smoke check, then verify it
   live before reporting.

Do one module per change. Keep shared helpers (`EqBars.qml`,
`IslandToggle.qml`, `widgetMeta.js`, ...) in `shell/island/` - never park a
file that a kept page still uses.

## Weather (to build)

No weather module, page, Feature or adapter exists yet. When building it,
create: `platform/weather` (adapter), a Feature in `shell/features.json`,
a catalog entry in `shell/modules.json`, `shell/island/WeatherPage.qml`, and
the Island loader/component/case lines. Then add it to a view.

## Already-unused helpers moved here

- `parked/island/AgentMark.qml` - superseded by `AgentBadge.qml`.
- `parked/island/WidgetsManager.qml` - no longer referenced.
