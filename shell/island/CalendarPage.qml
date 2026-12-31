import QtQuick
import QtQuick.Layouts
import ".."

// Agenda: browse months or upcoming events, add local events and get
// reminders. External calendar apps connect through calendar extensions.
Item {
  id: page

  property date today: new Date()
  property int monthOffset: 0
  property date selectedDate: new Date()
  property string viewMode: "month"
  property bool editing: false
  property bool formAllDay: false
  property int formDuration: 60
  property int formReminder: 10
  property string status: ""

  readonly property var monthNames: [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
  ]
  readonly property var dayNames: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
  readonly property var fullDayNames: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
  readonly property var durationOptions: [
    { minutes: 30, label: "30m" },
    { minutes: 60, label: "1h" },
    { minutes: 120, label: "2h" }
  ]
  readonly property var reminderOptions: [
    { minutes: -1, label: "None" },
    { minutes: 0, label: "At start" },
    { minutes: 10, label: "10m" },
    { minutes: 30, label: "30m" },
    { minutes: 60, label: "1h" }
  ]
  readonly property var shown: {
    var now = page.today
    return new Date(now.getFullYear(), now.getMonth() + page.monthOffset, 1)
  }
  readonly property var cells: {
    var base = page.shown
    var year = base.getFullYear()
    var month = base.getMonth()
    var firstDay = new Date(year, month, 1).getDay()
    var daysInMonth = new Date(year, month + 1, 0).getDate()
    var out = []
    var i
    for (i = 0; i < firstDay; i++) out.push({ day: "", empty: true, today: false, selected: false, count: 0 })
    for (i = 1; i <= daysInMonth; i++) {
      var date = new Date(year, month, i)
      out.push({
        day: String(i),
        empty: false,
        date: date,
        today: page.sameDay(date, page.today),
        selected: page.sameDay(date, page.selectedDate),
        count: page.countEventsOn(date)
      })
    }
    while (out.length % 7 !== 0) out.push({ day: "", empty: true, today: false, selected: false, count: 0 })
    return out
  }
  readonly property var dayEvents: {
    var list = Calendar.events || []
    var sel = page.selectedDate
    var out = []
    for (var i = 0; i < list.length; i++) {
      var d = new Date(Number(list[i].start) * 1000)
      if (d.getFullYear() === sel.getFullYear() && d.getMonth() === sel.getMonth() && d.getDate() === sel.getDate()) {
        out.push(list[i])
      }
    }
    return out
  }
  readonly property var agendaEvents: {
    var list = Calendar.events || []
    var now = Math.floor(page.today.getTime() / 1000)
    var out = []
    for (var i = 0; i < list.length && out.length < 30; i++) {
      var item = list[i]
      if (Number(item.end !== undefined && item.end !== null ? item.end : item.start) >= now) out.push(item)
    }
    return out
  }
  readonly property string selectedLabel: {
    var d = page.selectedDate
    return page.fullDayNames[d.getDay()] + ", " + page.monthNames[d.getMonth()].slice(0, 3) + " " + d.getDate()
  }
  readonly property int contentHeight: Math.min(372, Math.max(240, body.implicitHeight))
  implicitHeight: page.contentHeight

  function sameDay(a, b) {
    return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
  }

  function countEventsOn(date) {
    var list = Calendar.events || []
    var n = 0
    for (var i = 0; i < list.length; i++) {
      var d = new Date(Number(list[i].start) * 1000)
      if (d.getFullYear() === date.getFullYear() && d.getMonth() === date.getMonth() && d.getDate() === date.getDate()) n++
    }
    return n
  }

  function selectDate(date) {
    page.selectedDate = new Date(date.getFullYear(), date.getMonth(), date.getDate())
  }

  function goMonth(delta) {
    page.monthOffset += delta
    var target = new Date(page.today.getFullYear(), page.today.getMonth() + page.monthOffset, 1)
    page.selectedDate = target
  }

  function goToday() {
    var now = new Date()
    page.today = now
    page.monthOffset = 0
    page.selectedDate = new Date(now.getFullYear(), now.getMonth(), now.getDate())
  }

  function isoDate(date) {
    var m = date.getMonth() + 1
    var d = date.getDate()
    return date.getFullYear() + "-" + (m < 10 ? "0" : "") + m + "-" + (d < 10 ? "0" : "") + d
  }

  function fmtTime(event) {
    if (event.allday) return "All day"
    var d = new Date(Number(event.start) * 1000)
    var hh = d.getHours()
    var mm = d.getMinutes()
    return (hh < 10 ? "0" : "") + hh + ":" + (mm < 10 ? "0" : "") + mm
  }

  function fmtWhen(event) {
    var d = new Date(Number(event.start) * 1000)
    var day = page.monthNames[d.getMonth()].slice(0, 3) + " " + d.getDate()
    return day + " · " + page.fmtTime(event)
  }

  function openEditor() {
    titleField.text = ""
    dateField.text = page.isoDate(page.selectedDate)
    timeField.text = "09:00"
    descriptionField.text = ""
    page.formAllDay = false
    page.formDuration = 60
    page.formReminder = 10
    page.status = ""
    page.editing = true
    Qt.callLater(function() { titleField.inputItem.forceActiveFocus() })
  }

  function closeEditor() {
    page.editing = false
    page.status = ""
  }

  function saveEvent() {
    var title = String(titleField.text || "").trim()
    if (title === "") {
      page.status = "Add a title first"
      return
    }
    var dm = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(dateField.text || "").trim())
    if (!dm) {
      page.status = "Date must be YYYY-MM-DD"
      return
    }
    var year = Number(dm[1])
    var month = Number(dm[2]) - 1
    var day = Number(dm[3])
    var date = new Date(year, month, day)
    if (date.getFullYear() !== year || date.getMonth() !== month || date.getDate() !== day) {
      page.status = "That date does not exist"
      return
    }
    var startSec
    var endSec
    if (page.formAllDay) {
      startSec = Math.floor(new Date(year, month, day).getTime() / 1000)
      endSec = Math.floor(new Date(year, month, day + 1).getTime() / 1000)
    } else {
      var tm = /^(\d{1,2}):(\d{2})$/.exec(String(timeField.text || "").trim())
      if (!tm) {
        page.status = "Time must be HH:MM"
        return
      }
      var hh = Number(tm[1])
      var mm = Number(tm[2])
      if (hh > 23 || mm > 59) {
        page.status = "Time must be HH:MM"
        return
      }
      var start = new Date(year, month, day, hh, mm, 0, 0)
      startSec = Math.floor(start.getTime() / 1000)
      endSec = startSec + page.formDuration * 60
    }
    Calendar.addEvent({
      summary: title,
      start: startSec,
      end: endSec,
      allday: page.formAllDay,
      description: String(descriptionField.text || "").trim(),
      reminder: page.formReminder < 0 ? null : page.formReminder
    })
    page.selectedDate = date
    page.monthOffset = (year - page.today.getFullYear()) * 12 + (month - page.today.getMonth())
    page.editing = false
    page.status = "Event added"
  }

  function removeEvent(event) {
    Calendar.removeEvent(String(event.id || ""))
    page.status = "Event removed"
  }

  onVisibleChanged: if (page.visible) Calendar.refresh()
  Component.onCompleted: Calendar.refresh()

  Timer {
    interval: 30000
    repeat: true
    running: page.visible
    onTriggered: {
      var now = new Date()
      if (!page.sameDay(now, page.today)) page.today = now
    }
  }

  Flickable {
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: body.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: body
      width: parent.width
      spacing: 6

      // Header: month navigation, Today and Add
      RowLayout {
        width: parent.width
        height: 28
        spacing: 6

        CalendarIconButton {
          glyph: "‹"
          onClicked: page.goMonth(-1)
        }

        Text {
          Layout.fillWidth: true
          elide: Text.ElideRight
          text: page.monthNames[page.shown.getMonth()] + " " + page.shown.getFullYear()
          color: Config.color("foreground", "#e6dfd1")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 12
          font.bold: true
        }

        CalendarIconButton {
          glyph: "›"
          onClicked: page.goMonth(1)
        }

        HubButton {
          label: "Today"
          onClicked: page.goToday()
        }

        HubButton {
          visible: !page.editing
          label: "Add"
          onClicked: {
            page.viewMode = "month"
            page.openEditor()
          }
        }
      }

      // Month / Agenda tabs
      RowLayout {
        visible: !page.editing
        width: parent.width
        height: 26
        spacing: 6

        HubButton {
          label: "Month"
          selected: page.viewMode === "month"
          onClicked: page.viewMode = "month"
        }

        HubButton {
          label: "Agenda"
          selected: page.viewMode === "agenda"
          onClicked: page.viewMode = "agenda"
        }

        Item { Layout.fillWidth: true }

        Text {
          text: Calendar.events.length + " events"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }
      }

      // Month grid + selected day agenda
      Column {
        visible: !page.editing && page.viewMode === "month"
        width: parent.width
        spacing: 4

        Row {
          width: parent.width

          Repeater {
            model: page.dayNames

            Text {
              required property var modelData
              width: parent.width / 7
              horizontalAlignment: Text.AlignHCenter
              text: modelData
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }
          }
        }

        Grid {
          id: monthGrid
          width: parent.width
          columns: 7

          Repeater {
            model: page.cells

            Item {
              id: cell
              required property var modelData
              width: monthGrid.width / 7
              height: 28

              Rectangle {
                visible: !cell.modelData.empty && cell.modelData.selected
                anchors.centerIn: parent
                width: 24
                height: 24
                radius: 9
                color: Config.color("accent", "#4c8dff")
              }

              Rectangle {
                visible: !cell.modelData.empty && !cell.modelData.selected && cell.modelData.today
                anchors.centerIn: parent
                width: 24
                height: 24
                radius: 9
                color: "transparent"
                border.width: 1
                border.color: Config.color("islandHairlineStrong", "#4df04a32")
              }

              Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: cell.modelData.count > 0 ? -2 : 0
                text: cell.modelData.day
                color: cell.modelData.selected
                  ? "#ffffff"
                  : (cell.modelData.today ? Config.color("accent", "#f04a32") : Config.color("foreground", "#e6dfd1"))
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: cell.modelData.today || cell.modelData.selected
              }

              Row {
                visible: !cell.modelData.empty && cell.modelData.count > 0
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 1
                spacing: 2

                Repeater {
                  model: Math.min(3, cell.modelData.count || 0)

                  Rectangle {
                    width: 3
                    height: 3
                    radius: 1.5
                    color: cell.modelData.selected ? "#ffffff" : Config.color("accent", "#f04a32")
                  }
                }
              }

              MouseArea {
                anchors.fill: parent
                enabled: !cell.modelData.empty
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: page.selectDate(cell.modelData.date)
              }
            }
          }
        }

        Item { width: 1; height: 2 }

        RowLayout {
          width: parent.width
          height: 22

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.selectedLabel
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            font.bold: true
          }

          Text {
            visible: page.dayEvents.length > 0
            text: page.dayEvents.length + (page.dayEvents.length === 1 ? " event" : " events")
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }

        Text {
          visible: page.dayEvents.length === 0
          width: parent.width
          text: "No events on this day"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Repeater {
          model: page.dayEvents

          Item {
            id: dayRow
            required property var modelData
            readonly property bool hovered: rowMouse.containsMouse
            readonly property string note: String(modelData.description || "").trim()
            width: parent.width
            height: dayRow.note !== "" ? 46 : 34

            Rectangle {
              anchors.fill: parent
              radius: 10
              color: dayRow.hovered
                ? Config.color("islandSurfaceHover", "#1fe6dfd1")
                : Config.color("islandSurface", "#12e6dfd1")
              border.width: 1
              border.color: Config.color("islandHairline", "#26f04a32")
            }

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              width: 62
              elide: Text.ElideRight
              text: page.fmtTime(dayRow.modelData)
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
              font.bold: true
            }

            Column {
              anchors.left: parent.left
              anchors.leftMargin: 80
              anchors.right: dayRow.modelData.local === true ? removeBtn.left : parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              spacing: 1

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: String(dayRow.modelData.summary || "")
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              Text {
                visible: dayRow.note !== ""
                width: parent.width
                elide: Text.ElideRight
                text: dayRow.note
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }
            }

            Rectangle {
              id: removeBtn
              visible: dayRow.modelData.local === true
              anchors.right: parent.right
              anchors.rightMargin: 6
              anchors.verticalCenter: parent.verticalCenter
              width: 22
              height: 22
              radius: 7
              color: removeMouse.containsMouse
                ? Config.color("islandSurfaceHover", "#1fe6dfd1")
                : "transparent"

              Glyph {
                anchors.centerIn: parent
                text: "×"
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 12
              }

              MouseArea {
                id: removeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: page.removeEvent(dayRow.modelData)
              }
            }

            MouseArea {
              id: rowMouse
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.NoButton
              // Keep clicks from clearing selection; hover only.
            }
          }
        }
      }

      // Agenda list
      Column {
        visible: !page.editing && page.viewMode === "agenda"
        width: parent.width
        spacing: 4

        Text {
          text: "UPCOMING"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Text {
          visible: page.agendaEvents.length === 0
          width: parent.width
          text: "No upcoming events · add one with Add"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Repeater {
          model: page.agendaEvents

          Item {
            id: agendaRow
            required property var modelData
            readonly property bool hovered: agendaMouse.containsMouse
            readonly property string note: String(modelData.description || "").trim()
            width: parent.width
            height: agendaRow.note !== "" ? 48 : 36

            Rectangle {
              anchors.fill: parent
              radius: 10
              color: agendaRow.hovered
                ? Config.color("islandSurfaceHover", "#1fe6dfd1")
                : Config.color("islandSurface", "#12e6dfd1")
              border.width: 1
              border.color: Config.color("islandHairline", "#26f04a32")
            }

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              width: 92
              elide: Text.ElideRight
              text: page.fmtWhen(agendaRow.modelData)
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
              font.bold: true
            }

            Column {
              anchors.left: parent.left
              anchors.leftMargin: 110
              anchors.right: agendaRow.modelData.local === true ? agendaRemove.left : parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              spacing: 1

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: String(agendaRow.modelData.summary || "")
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              Text {
                visible: agendaRow.note !== ""
                width: parent.width
                elide: Text.ElideRight
                text: agendaRow.note
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }
            }

            Rectangle {
              id: agendaRemove
              visible: agendaRow.modelData.local === true
              anchors.right: parent.right
              anchors.rightMargin: 6
              anchors.verticalCenter: parent.verticalCenter
              width: 22
              height: 22
              radius: 7
              color: agendaRemoveMouse.containsMouse
                ? Config.color("islandSurfaceHover", "#1fe6dfd1")
                : "transparent"

              Glyph {
                anchors.centerIn: parent
                text: "×"
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 12
              }

              MouseArea {
                id: agendaRemoveMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: page.removeEvent(agendaRow.modelData)
              }
            }

            MouseArea {
              id: agendaMouse
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.NoButton
            }
          }
        }
      }

      // Add-event form
      Rectangle {
        visible: page.editing
        width: parent.width
        height: form.implicitHeight + 24
        radius: 14
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: Config.color("islandHairline", "#26f04a32")

        Column {
          id: form
          x: 12
          y: 12
          width: parent.width - 24
          spacing: 10

          Text {
            text: "Add event"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
            font.bold: true
          }

          Column {
            width: parent.width
            spacing: 4

            Text {
              text: "TITLE"
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
              font.bold: true
            }

            CalendarField {
              id: titleField
              width: parent.width
              placeholder: "What is happening?"
            }
          }

          RowLayout {
            width: parent.width
            spacing: 8

            Column {
              Layout.fillWidth: true
              spacing: 4

              Text {
                text: "DATE"
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 8
                font.bold: true
              }

              CalendarField {
                id: dateField
                width: parent.width
                placeholder: "YYYY-MM-DD"
              }
            }

            Column {
              Layout.preferredWidth: 82
              spacing: 4

              Text {
                text: "TIME"
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 8
                font.bold: true
              }

              CalendarField {
                id: timeField
                width: parent.width
                placeholder: "HH:MM"
                enabled: !page.formAllDay
                opacity: page.formAllDay ? 0.4 : 1
              }
            }

            HubButton {
              label: "All day"
              selected: page.formAllDay
              implicitHeight: 32
              Layout.alignment: Qt.AlignBottom
              onClicked: page.formAllDay = !page.formAllDay
            }
          }

          Column {
            visible: !page.formAllDay
            width: parent.width
            spacing: 4

            Text {
              text: "DURATION"
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
              font.bold: true
            }

            Row {
              spacing: 6

              Repeater {
                model: page.durationOptions

                HubButton {
                  required property var modelData
                  label: modelData.label
                  selected: page.formDuration === modelData.minutes
                  onClicked: page.formDuration = modelData.minutes
                }
              }
            }
          }

          Column {
            width: parent.width
            spacing: 4

            Text {
              text: "REMIND ME"
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
              font.bold: true
            }

            Row {
              spacing: 6

              Repeater {
                model: page.reminderOptions

                HubButton {
                  required property var modelData
                  label: modelData.label
                  selected: page.formReminder === modelData.minutes
                  onClicked: page.formReminder = modelData.minutes
                }
              }
            }
          }

          Column {
            width: parent.width
            spacing: 4

            Text {
              text: "OBSERVATION"
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
              font.bold: true
            }

            CalendarField {
              id: descriptionField
              width: parent.width
              placeholder: "Notes, context, location…"
            }
          }

          RowLayout {
            width: parent.width
            spacing: 6

            HubButton {
              label: "Save event"
              selected: true
              onClicked: page.saveEvent()
            }

            HubButton {
              label: "Cancel"
              onClicked: page.closeEditor()
            }

            Item { Layout.fillWidth: true }

            Text {
              visible: page.status !== ""
              Layout.fillWidth: true
              horizontalAlignment: Text.AlignRight
              elide: Text.ElideRight
              text: page.status
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }
          }
        }
      }

      Text {
        visible: !page.editing && page.viewMode === "month" && page.status !== ""
        text: page.status
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      Item { width: 1; height: 2 }
    }
  }
}
