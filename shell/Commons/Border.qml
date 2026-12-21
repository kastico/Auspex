pragma Singleton
import QtQuick

// Borders are plain descriptors so plugins can pass them around as `var`.
QtObject {
  function flat(color, width) {
    var w = width === undefined || width === null ? 1 : Number(width)
    return { color: color, width: w, left: w, right: w, top: w, bottom: w }
  }
  function none() { return flat("transparent", 0) }
  function left(spec) { return spec && spec.left !== undefined ? Number(spec.left) : 0 }
  function right(spec) { return spec && spec.right !== undefined ? Number(spec.right) : 0 }
  function top(spec) { return spec && spec.top !== undefined ? Number(spec.top) : 0 }
  function bottom(spec) { return spec && spec.bottom !== undefined ? Number(spec.bottom) : 0 }
  function color(spec, fallback) { return spec && spec.color !== undefined ? spec.color : (fallback || "transparent") }
  function controlSpec(state, foreground, accent) {
    if (state === "focus") return flat(accent || "#f04a32", 1)
    if (state === "selected") return flat(accent || "#f04a32", 1)
    if (state === "hover-cursor" || state === "hover") return flat(Util.alpha(foreground || "#e6dfd1", 0.45), 1)
    return flat(Util.alpha(foreground || "#e6dfd1", 0.18), 1)
  }
  function surfaceSpec(section, role, fallback, width) {
    return flat(fallback || "#40f04a32", width || 1)
  }
  function localOrSurfaceSpec(section, role, localColor, fallback, width) {
    return flat(localColor || fallback || "#40f04a32", width || 1)
  }
}
