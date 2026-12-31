# UI and UX rules

Practical rules for shell pages, forms and controls. The visual language itself
is in `docs/adr/0010-visual-language.md`; icon rendering is in
`docs/adr/0011-glyph-ink-centering.md`.

## Layout

- Every control belongs to an explicit **row or column**. Nothing floats at an
  arbitrary `x`/`y` beside a control unless it is anchored to that control.
- Controls in the same row share **one height and one vertical centre**. Never
  let a button shrink to its `implicitHeight` while the inputs beside it are
  taller: a form input and the button next to it are both 32px.
- Controls stacked in a column share the **same left edge and width** unless
  their content requires otherwise.
- When a label sits above a field, a button in that row belongs to the **field
  sub-row**, not the label sub-row. Either add an equal spacer/label above the
  button or bottom-align it and give it the field height.
- Use the spacing scale `4 / 6 / 8 / 10 / 12`. Form cards use 12px padding and
  8px vertical gaps; chip rows use 6px gaps.
- `Row` for fixed-size chips and buttons. `RowLayout` only when at least one
  child genuinely fills the remaining width (`Layout.fillWidth: true`).
  `Repeater` children in a `RowLayout` stretch unpredictably when no child fills.
- Keep the island readable at `~480-540px` width. Wrap tall page content in a
  `Flickable` capped at `contentHeight` (calendar uses 372px) and keep the
  primary actions visible without scrolling when possible.

## Forms

Calendar's Add-event form is the reference:

1. Card title (`Add event`, 11px bold).
2. Small uppercase field labels (`TITLE`, `DATE`, `TIME`, `DURATION`,
   `REMIND ME`, `OBSERVATION`): 8px, bold, muted colour.
3. Full-width fields for long text (`TITLE`), split rows for short fields
   (`DATE`, `TIME`, `All day`) sharing the same field height.
4. Choice chips grouped by meaning in their own left-aligned `Row`; selected
   chip uses the accent colour.
5. Primary action (`Save event`) first, secondary (`Cancel`) right after it,
   status message right-aligned on the same row.
6. One close path only: hide the page-level `Add` button while the form is open
   instead of showing `Add`, `Close`, and `Cancel` together.
7. Validate in the form and show the reason next to the actions; keep the form
   open until valid.
8. Every optional note/observation field is persisted with the record and
   shown in list rows as a muted second line.

## Controls

- Form fields: 32px high, radius 10, 11px text, 11px horizontal padding,
  accent border on focus, muted placeholder; disabled fields dim to 0.4.
- Small buttons (`HubButton`): 28px high, radius 9, 10px DemiBold label,
  accent fill when selected, visible focus ring, pointer cursor on hover.
- Nav icon buttons: 28×28 to match `HubButton` height in the same row.
- Large / section buttons use the same row height as their sibling inputs.
- Delete/row actions: 22×22 hit area, vertically centred, right-anchored with
  6px margin from the row edge. Hover fills the island surface.
- Icon-only buttons use `Glyph` (`shell/Glyph.qml`), never plain `Text` +
  `anchors.centerIn` (ADR 0011).

## Lists and rows

- Rows fill the page width with 10px radius, 1px hairline and a hover fill.
- Fixed row density: 34-36px single-line, 46-48px with an observation line.
- Time/date column gets a fixed width (62-92px); title gets `Layout/anchors`
  fill; the delete action sits on the right and never overlaps the title.
- Empty states say what is missing and how to add it (`No events on this day`,
  `No upcoming events · add one with Add`).

## Typography and tokens

- Use `Config.color(...)` and `Config.value(Config.font, ...)` with fallbacks;
  never hard-code a palette that ignores `~/.config/auspex/tokens.json`.
- Sizes in island pages: 8px uppercase section labels, 9px muted metadata,
  10px body monospace, 11-12px titles, 15px page headers.
- Casing: Title Case for buttons and row titles; UPPERCASE for section labels
  and field labels.
- Keep line lengths short; elide long labels and show full text in the form or
  detail view.

## Interaction and verification

- Every clickable control has `hoverEnabled`, `PointingHandCursor`, a hover
  state and an accessible name where it is icon-only.
- Check the live result with a screenshot; do not assume QML geometry is
  aligned because it compiles.
- Before reporting: `./tests/run.sh`, `qs -p ./shell` smoke check, and the live
  log `ERROR|WARN scene|ReferenceError|TypeError|Unable` scan.
- Re-read this file when adding or changing an island page, settings card or
  form.
