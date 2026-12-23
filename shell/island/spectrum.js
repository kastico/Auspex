.pragma library

// Shared maths for the music visuals. Attack is fast so a band snaps up on the
// beat; release is short so it falls back without trailing.

function step(current, target, attack, release) {
  var k = target > current ? attack : release
  return current + (target - current) * k
}

function stepAll(current, targets, attack, release) {
  var out = []
  for (var i = 0; i < targets.length; i++) {
    out.push(step(Number(current[i]) || 0, Number(targets[i]) || 0, attack, release))
  }
  return out
}

// Band value at a 0..1 position, linearly interpolated between the bands.
function bandAt(bands, position) {
  if (!bands || bands.length === 0) return 0
  var spot = Math.max(0, Math.min(1, position)) * (bands.length - 1)
  var low = Math.floor(spot)
  var high = Math.min(bands.length - 1, low + 1)
  var f = spot - low
  return (Number(bands[low]) || 0) * (1 - f) + (Number(bands[high]) || 0) * f
}

// Even-odd ray cast: is (x, y) inside the closed polygon?
function inside(poly, x, y) {
  var c = false
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    var xi = poly[i].x, yi = poly[i].y, xj = poly[j].x, yj = poly[j].y
    if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c
  }
  return c
}

// Points spaced `gap` apart along a polyline (closed when `closed` is true).
function resample(list, gap, closed) {
  var out = []
  var n = list.length
  var segments = closed ? n : n - 1
  var carry = 0
  for (var i = 0; i < segments; i++) {
    var a = list[i]
    var b = list[(i + 1) % n]
    var dx = b.x - a.x
    var dy = b.y - a.y
    var len = Math.sqrt(dx * dx + dy * dy)
    if (len === 0) continue
    var d = carry
    while (d < len) {
      out.push({ x: a.x + dx * d / len, y: a.y + dy * d / len })
      d += gap
    }
    carry = d - len
  }
  // An open polyline also keeps its final point.
  if (!closed && n > 1) out.push({ x: list[n - 1].x, y: list[n - 1].y })
  return out
}
