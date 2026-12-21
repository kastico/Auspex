# Owner state lives in ~/.config/auspex

Owner configuration is plain JSON under `~/.config/auspex/`: `tokens.json` for
theme and layout, `features.json` for which Features are installed and enabled,
and per-Feature state files. Everything is human-readable and dotfiles
friendly, and can be exported and imported from the Feature hub.

One file per concern instead of a single defaults domain keeps diffs small,
lets a broken Feature state be deleted without touching the rest, and makes
the token layer (theme/layout) independent of Feature state.

**Considered options**: one settings file for everything (conflicts and
deletions are riskier), a database (opaque, not dotfiles friendly).
