# Glyph icons centre on ink, not the font line box

## Context

Buttons and tiles use single character icons, many from symbol fallback fonts
or Nerd Font private-use ranges. `Text` lays those glyphs out inside a shared
font line box, so `anchors.centerIn` left `‹`, `▦`, search, play/pause and
other icons visibly off-centre by a pixel or more depending on the fallback
font. Fixing them one component at a time was repeated and incomplete.

## Decision

Single icon glyphs are rendered with `shell/Glyph.qml`, which measures the
glyph with `FontMetrics` and `TextMetrics.tightBoundingRect`, sizes the item
to the ink bounds, and offsets the inner `Text` so the visible glyph sits in
the middle of whatever anchors, rows or tiles host it.

`Glyph` is for single icon glyphs only. Labels, mixed text and glyphs embedded
in a label string stay regular `Text`.

## Consequences

- Button icons stay centred regardless of font, fallback glyph or icon size.
- Icon-only `Text` items must not be reintroduced with `anchors.centerIn`.
- Inline arrows inside label strings (for example `"⌄  Options"`) are outside
  this rule until split into a glyph and a label.
