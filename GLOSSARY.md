# Auspex

A standalone Linux suite built around an **Island** at the top of the screen
and a catalog of installable **Features** behind it. It takes its feature set
and interface as inspiration from a macOS menu-bar app but shares no code with
it.

## Language

**Reference app**:
The macOS menu-bar suite whose feature set and interface are the design
reference for Auspex. Auspex is not a port and shares no code with it.
_Avoid_: upstream, original

**Feature**:
One self-contained thing the suite can install or uninstall, for example the
Mixer or Clipboard history. An uninstalled **Feature** disappears from the
interface and does not load.
_Avoid_: module, plugin, add-on, tool

**Feature catalog**:
The complete list of **Features**, grouped into **Feature groups**.

**Feature group**:
One named area of the **Feature catalog** that clusters related **Features**
(Sound, Island, Monitor, ...).

**Feature hub**:
The settings surface where **Features** are installed, removed and enabled,
and where each **Feature**'s own settings live.
_Avoid_: plugin manager, extensions window

**Preset**:
A named selection of **Features** offered on first run so a new user starts
from a sensible set.

**Island**:
The pill at the top of the screen that expands into a panel; the suite's
anchor and home for music, notifications, timers, agents and quick tools.
_Avoid_: notch, dynamic island

**Platform adapter**:
A boundary that hides a system or compositor capability behind one contract,
so **Features** ask for the capability and never for the tool behind it.
_Avoid_: backend, integration, helper

**Capability**:
Something the environment must provide for a **Feature** to work, such as
compositor control, an audio service, input interception or a package manager.
_Avoid_: permission

**Access page**:
The page in the **Feature hub** that lists the **Capabilities** enabled
**Features** need, what is missing and how to provide it.
_Avoid_: permissions page

**Input helper**:
The optional long-lived helper that reads keyboard and mouse events below the
compositor for the input **Features**. It runs only while an input **Feature**
is installed.
_Avoid_: input daemon, grabber

**Capture editor**:
The overlay window that opens on a new screenshot to annotate, redact, crop,
add a backdrop or watermark, then save, copy or pin it.

**Pinned capture**:
A floating always-on-top screenshot card created from the capture editor.

**Compositor tier**:
How much of Auspex a compositor supports: Tier 1 Hyprland (full), Tier 2
other layer-shell Wayland (island, panels, system features plus adapters),
Tier 3 X11/GNOME (fallback only).

**Mirror watcher**:
The fallback notification listener that shows notifications in the Island when
another process owns `org.freedesktop.Notifications`.

**Module**:
An addable Island part: built-in content or tool, hosted widget, or
third-party extension. Modules are declared in `shell/modules.json`, extension
manifests and widget files.
_Avoid_: tile (in settings context), plugin

**View**:
An ordered set of module instances plus side-button targets, stored in
`shell/views/*.json` (defaults) and `~/.config/auspex/views.json` (user
overrides and custom views). The active view decides what the Island shows.
_Avoid_: profile (for views), layout preset

**Extension**:
A third-party or user module under `~/.config/auspex/extensions/<id>/` with a
manifest and `Module.qml` (Island page) and/or `BarWidget.qml`.

**Glyph**:
A single icon character rendered by `shell/Glyph.qml`, which centres its ink
bounds inside buttons, tiles and rows. Not a text label.
_Avoid_: icon text, symbol span

**Calendar source**:
A calendar extension (`entryPoints.calendar`) that supplies events to the
Calendar page through `Calendar.qml`; app integrations such as Proton or
Tutanota Calendar live here, never in the Calendar core.

**Agent source**:
An agent extension (`entryPoints.agents`) that supplies AI agent sessions to
the AI Agents page through `AgentSources` and may handle reply/interrupt for
those agents; built-in sessions come from `platform/agents`.
