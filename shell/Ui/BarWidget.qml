import QtQuick
import qs.Commons

// Base item for legacy bar widgets mounted directly in a bar slot.
Item {
  id: root

  property var bar: null
  property string moduleName: ""
  property var settings: ({})
  property bool popoutSwitchClosing: false

  readonly property bool vertical: bar ? !!bar.vertical : false
  readonly property int barSize: bar && bar.barSize ? bar.barSize : 31

  function setting(name, fallback) {
    var value = settings ? settings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }
  function closeForPopoutSwitch() { close() }
  function open() {}
  function close() {}
  function toggle() {}
}
