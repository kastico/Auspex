# __NAME__

Calendar source extension scaffolded from `templates/calendar-extension`.

Put an ICS feed URL in `config.json` next to this file:

```json
{ "url": "https://example.com/calendar.ics" }
```

Copy the folder to `~/.config/auspex/extensions/__ID__/` and restart the
shell. The calendar source is loaded when the Calendar Feature is installed;
it contributes events to the Calendar page and agenda. Swap `Calendar.qml`
for an app-specific implementation (Proton Calendar, Tutanota Calendar,
CalDAV, ...) as long as it exposes `property var events` as described in
`docs/EXTENDING.md`.
