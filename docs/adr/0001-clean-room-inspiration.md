# Clean-room inspiration, not a port

Auspex reproduces the feature set and interface of a macOS menu-bar suite on
Linux, but it is not a port of it: no code, assets or strings are copied. The
reference app is an example of behaviour and design only.

The reference is written in Swift/AppKit and cannot run on Linux, so a port
would be a rewrite anyway. Keeping it clean-room lets Auspex choose its own
architecture, license and name, and keeps the reference app's name out of the
repository, README and interface.

**Consequences**: the reference's source may be read to understand behaviour,
but every file in Auspex is our own. Upstream copyright notices do not apply.
