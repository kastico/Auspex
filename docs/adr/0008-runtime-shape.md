# One Quickshell process, one optional input helper

All UI and background polling live in one Quickshell process; platform
adapters run on demand as short-lived processes. The only long-lived helper is
`auspex-input`, started only while an input feature is installed, because
keyboard and mouse interception below the compositor cannot happen inside a
Wayland/X11 client.

This keeps the suite light (one process, plus one helper only when the user
installs an input feature) and keeps Features independent of each other.
