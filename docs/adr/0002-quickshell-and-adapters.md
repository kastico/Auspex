# QML on Quickshell, system work behind adapters

Every surface is QML drawn by Quickshell; system and compositor capabilities
are reached through executable platform adapters (Python for logic, POSIX
shell for thin wrappers) and existing CLI tools.

Quickshell draws Wayland and X11 surfaces and already hosts the Island, and one
process can own every surface, which keeps memory low. Adapters are the seam
that keeps Features independent of the compositor and the distro. The UI does
not call compositor commands or package managers directly.

**Considered options**: Swift (unavailable on Linux), GTK/eww (less capable,
another toolkit to maintain), a native C++ Qt app (more code to write, slower
to iterate).
