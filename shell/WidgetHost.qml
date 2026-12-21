import QtQuick
import Quickshell
import Quickshell.Io
import "."

// Resolves a token widget entry to a QML source.
//   "Clock"              built-in shell/widgets/Clock.qml
//   "Name"               ~/.config/auspex/widgets/Name.qml, then extension Name
//   "/path/Foo.qml"      explicit QML file
//   "ext:my-extension"   ~/.config/auspex/extensions/my-extension/ (manifest or BarWidget.qml)
Item {
  id: host

  required property var modelData
  property var ui
  property var notifier
  readonly property string spec: typeof modelData === "string"
    ? modelData
    : (modelData && (modelData.source || modelData.id) ? String(modelData.source || modelData.id) : "")
  readonly property var contentItem: loader.item

  // A widget that hides itself (no Bluetooth adapter, no battery) still owns
  // the loader item, so collapse its slot instead of leaving an empty gap.
  readonly property bool collapsed: loader.item ? !loader.item.visible : false
  implicitWidth: collapsed ? 0 : (loader.item ? loader.item.implicitWidth : 0)
  implicitHeight: collapsed ? 0 : (loader.item ? loader.item.implicitHeight : 0)

  property var queue: []

  function fileUrl(path) {
    if (path.indexOf("file:") === 0) return path
    if (path.charAt(0) === "/") return "file://" + path
    return path
  }

  function addQml(path) {
    if (path) host.queue.push({ path: path, manifest: false })
  }

  function addExtension(dir) {
    host.queue.push({ path: dir + "/manifest.json", manifest: true, dir: dir })
    host.queue.push({ path: dir + "/BarWidget.qml", manifest: false, dir: dir })
  }

  function buildQueue() {
    host.queue = []
    var spec = host.spec
    if (!spec) return

    var configDir = Config.userDir
    // Optional read-only Numen integration: reuse its installed widgets when
    // Auspex does not have its own copy.
    var numenDir = Config.integrateNumen && (!Config.tokens.integration || Config.tokens.integration.extensions !== false)
      ? Config.numenDir : ""
    var home = Quickshell.env("HOME") || ""

    if (spec.indexOf("ext:") === 0) {
      host.addExtension(configDir + "/extensions/" + spec.slice(4))
      if (numenDir !== "") host.addExtension(numenDir + "/extensions/" + spec.slice(4))
    } else if (spec.indexOf("file://") === 0) {
      host.addQml(spec.slice(7))
    } else if (spec.charAt(0) === "/") {
      host.addQml(spec)
    } else if (spec.indexOf("~/") === 0) {
      host.addQml(home + spec.slice(1))
    } else if (spec.indexOf("/") >= 0 || spec.slice(-4) === ".qml") {
      host.addQml(Quickshell.shellPath(spec))
      host.addQml(configDir + "/" + spec)
      host.addQml(configDir + "/widgets/" + spec)
    } else {
      host.addQml(Quickshell.shellPath("widgets/" + spec + ".qml"))
      host.addQml(configDir + "/widgets/" + spec + ".qml")
      if (numenDir !== "") host.addQml(numenDir + "/widgets/" + spec + ".qml")
      host.addExtension(configDir + "/extensions/" + spec)
      if (numenDir !== "") host.addExtension(numenDir + "/extensions/" + spec)
    }

    host.next()
  }

  function next() {
    if (!host.queue.length) {
      console.warn("Auspex: widget not found: " + host.spec)
      return
    }
    var item = host.queue.shift()
    probe.manifestMode = item.manifest === true
    probe.extDir = item.dir || ""
    Qt.callLater(function() {
      probe.path = item.path
      probe.reload()
    })
  }

  function loadManifest(text, dir) {
    try {
      var manifest = JSON.parse(text)
      var entry = manifest.entryPoints && manifest.entryPoints.barWidget
        ? manifest.entryPoints.barWidget
        : (manifest.barWidget && manifest.barWidget.entry ? manifest.barWidget.entry : "BarWidget.qml")
      loader.source = host.fileUrl(dir + "/" + entry)
    } catch (e) {
      console.warn("Auspex: invalid extension manifest in " + dir)
      host.next()
    }
  }

  Component.onCompleted: host.buildQueue()

  FileView {
    id: probe
    property bool manifestMode: false
    property string extDir: ""
    blockLoading: true
    printErrors: false
    onLoaded: {
      if (probe.manifestMode) host.loadManifest(text(), probe.extDir)
      else loader.source = host.fileUrl(probe.path)
    }
    onLoadFailed: Qt.callLater(host.next)
  }

  ExtensionHostBar { id: hostBar }

  Loader {
    id: loader
    anchors.fill: parent
    onStatusChanged: if (loader.status === Loader.Error) Qt.callLater(host.next)
    onLoaded: {
      if (!item) return
      if ("ui" in item) item.ui = host.ui
      if ("notifier" in item) item.notifier = host.notifier
      if ("bar" in item && !item.bar) item.bar = hostBar
    }
  }
}
