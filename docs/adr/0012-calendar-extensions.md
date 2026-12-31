# Calendar core is the agenda; app integrations are extensions

## Context

The calendar needs to stay a small, dependable agenda: browse months, add
local events and get reminders. Connecting third-party calendars (Proton
Calendar, Tutanota Calendar, CalDAV, ICS feeds) drags authentication,
network clients and per-service quirks into the core and ages badly.

## Decision

- `platform/calendar` owns local events (`~/.config/auspex/calendar-events.json`),
  reminder state, and iCalendar parsing from configured folders.
- `shell/Calendar.qml` merges base events with events supplied by calendar
  source extensions and drives reminders.
- External integrations are extensions with `entryPoints.calendar` pointing at
  a trusted local `Calendar.qml` that exposes `property var events` and an
  optional `refresh()`. `platform/modules` reports the validated entry path;
  `shell/Calendar.qml` injects `moduleId`, `extensionDir` and `platformDir`.
- `templates/calendar-extension` is the starting point; it fetches an ICS URL
  and parses it with `platform/calendar parse <dir>`.

## Consequences

- Proton/Tutanota integrations can be installed or removed without touching
  the calendar core.
- Calendar-only extensions appear in the catalog but not as Island modules.
- Reminder state and local event storage stay in core and are covered by
  `tests/test_calendar.py`; extension parsing is covered by
  `tests/test_modules.py`.
