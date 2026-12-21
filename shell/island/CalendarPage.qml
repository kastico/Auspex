import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Month grid and upcoming appointments from iCalendar files in the calendar
// folder (~/.config/auspex/calendar).
Item {
  id: page

  property var events: []
  property int monthOffset: 0
  property date today: new Date()

  readonly property var monthNames: [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
  ]
  readonly property var dayNames: ["S", "M", "T", "W", "T", "F", "S"]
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
    for (i = 0; i < firstDay; i++) out.push({ day: "", today: false, hasEvent: false })
    for (i = 1; i <= daysInMonth; i++) {
      out.push({ day: String(i), today: page.isToday(year, month, i), hasEvent: page.hasEventOn(year, month, i) })
    }
    while (out.length % 7 !== 0) out.push({ day: "", today: false, hasEvent: false })
    return out
  }
  readonly property int weeks: Math.ceil(page.cells.length / 7)
  readonly property int upcomingShown: Math.min(page.events.length, 3)
  readonly property int contentHeight: 26 + 6 + 14 + page.weeks * 24 + 10 + 16
    + (page.upcomingShown === 0 ? 18 : page.upcomingShown * 24)

  implicitHeight: page.contentHeight

  function isToday(year, month, day) {
    var now = page.today
    return now.getFullYear() === year && now.getMonth() === month && now.getDate() === day
  }

  function hasEventOn(year, month, day) {
    for (var i = 0; i < page.events.length; i++) {
      var d = new Date(page.events[i].start * 1000)
      if (d.getFullYear() === year && d.getMonth() === month && d.getDate() === day) return true
    }
    return false
  }

  function refresh() {
    if (!calendarProc.running) calendarProc.running = true
  }

  function fmtTime(epoch, allday) {
    var d = new Date(epoch * 1000)
    var label = page.monthNames[d.getMonth()].slice(0, 3) + " " + d.getDate()
    if (allday) return label
    var hh = d.getHours()
    var mm = d.getMinutes()
    return label + " · " + (hh < 10 ? "0" : "") + hh + ":" + (mm < 10 ? "0" : "") + mm
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: calendarProc
    command: [Config.platformDir + "/calendar"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.events = Array.isArray(data.events) ? data.events : []
        } catch (e) {
          page.events = []
        }
      }
    }
  }

  Timer {
    interval: 60000
    repeat: true
    running: page.visible
    onTriggered: {
      page.today = new Date()
      page.refresh()
    }
  }

  Column {
    width: parent.width
    spacing: 0

    // Month header
    Item {
      width: parent.width
      height: 26

      Row {
        anchors.centerIn: parent
        spacing: 12

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 24
          radius: 8
          color: prevMouse.containsMouse ? Config.color("islandSurfaceHover", "#1fe6dfd1") : "transparent"

          Text {
            anchors.centerIn: parent
            text: "‹"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 16
          }

          MouseArea {
            id: prevMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: page.monthOffset--
          }
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: page.monthNames[page.shown.getMonth()] + " " + page.shown.getFullYear()
          color: Config.color("foreground", "#e6dfd1")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 12
          font.bold: true
        }

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 24
          radius: 8
          color: nextMouse.containsMouse ? Config.color("islandSurfaceHover", "#1fe6dfd1") : "transparent"

          Text {
            anchors.centerIn: parent
            text: "›"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 16
          }

          MouseArea {
            id: nextMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: page.monthOffset++
          }
        }
      }
    }

    Item { width: 1; height: 6 }

    // Weekday header
    Item {
      width: parent.width
      height: 14

      Row {
        width: parent.width

        Repeater {
          model: page.dayNames

          Text {
            required property var modelData
            width: page.width / 7
            horizontalAlignment: Text.AlignHCenter
            text: modelData
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
          }
        }
      }
    }

    // Month grid
    Grid {
      width: page.width
      columns: 7

      Repeater {
        model: page.cells

        Item {
          id: cell
          required property var modelData
          width: page.width / 7
          height: 24

          Rectangle {
            visible: cell.modelData.today
            anchors.centerIn: parent
            width: 20
            height: 20
            radius: 10
            color: Config.color("selectedFill", "#26f04a32")
            border.width: 1
            border.color: Config.color("islandHairlineStrong", "#4df04a32")
          }

          Text {
            anchors.centerIn: parent
            text: cell.modelData.day
            color: cell.modelData.today ? Config.color("accent", "#f04a32") : Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            font.bold: cell.modelData.today
          }

          Rectangle {
            visible: cell.modelData.hasEvent
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            width: 3
            height: 3
            radius: 1.5
            color: Config.color("accent", "#f04a32")
          }
        }
      }
    }

    Item { width: 1; height: 10 }

    Text {
      text: "upcoming"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 8
      font.bold: true
      bottomPadding: 4
    }

    Text {
      visible: page.events.length === 0
      width: parent.width
      elide: Text.ElideRight
      text: "no upcoming appointments · add .ics files to ~/.config/auspex/calendar"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 9
    }

    Repeater {
      model: page.events.slice(0, page.upcomingShown)

      Item {
        id: eventRow
        required property var modelData
        width: page.width
        height: 24

        Text {
          id: whenText
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: 96
          elide: Text.ElideRight
          text: page.fmtTime(eventRow.modelData.start, eventRow.modelData.allday)
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Text {
          anchors.left: whenText.right
          anchors.leftMargin: 8
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          elide: Text.ElideRight
          text: eventRow.modelData.summary || ""
          color: Config.color("foreground", "#e6dfd1")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }
      }
    }
  }
}
