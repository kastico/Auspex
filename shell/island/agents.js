.pragma library

var palette = ["#4c8dff", "#bf5af2", "#30d158", "#ff9f0a", "#ff375f", "#64d2ff", "#ff453a", "#5e5ce6"]

var providers = {
  pi: { name: "Pi", glyph: "π", tint: "#F0954A" },
  opencode: { name: "OpenCode", glyph: "OC", tint: "#0FBA82" },
  claude: { name: "Claude Code", glyph: "✳", tint: "#D97857" },
  codex: { name: "Codex", glyph: "</>", tint: "#7D99FF" },
  gemini: { name: "Gemini", glyph: "✦", tint: "#8E9BFF" },
  copilot: { name: "Copilot", glyph: "∞", tint: "#4DC7AD" },
  cursor: { name: "Cursor", glyph: "▰", tint: "#A78BFA" },
  aider: { name: "Aider", glyph: "A", tint: "#C7A6FF" },
  goose: { name: "Goose", glyph: "G", tint: "#9A9A9A" },
  agy: { name: "Agy", glyph: "A", tint: "#9A9A9A" }
}

function info(id, name) {
  var provider = providers[id]
  if (provider) return { name: name || provider.name, glyph: provider.glyph, tint: provider.tint }
  var label = name || id || "agent"
  return { name: label, glyph: label.slice(0, 1).toUpperCase(), tint: "#9A9A9A" }
}

function statusLabel(status) {
  switch (status) {
  case "attention": return "needs approval"
  case "working": return "working"
  case "running": return "active"
  case "waiting": return "waiting"
  case "idle": return "idle"
  case "done": return "done"
  default: return status || "idle"
  }
}

function formatClock(seconds) {
  var s = Math.max(0, Math.floor(seconds || 0))
  var h = Math.floor(s / 3600)
  var m = Math.floor((s % 3600) / 60)
  var sec = s % 60
  if (h > 0) return h + ":" + (m < 10 ? "0" : "") + m + ":" + (sec < 10 ? "0" : "") + sec
  return m + ":" + (sec < 10 ? "0" : "") + sec
}

function formatTokens(n) {
  if (!n || n <= 0) return ""
  if (n >= 1000000) return (n / 1000000).toFixed(1).replace(/\.0$/, "") + "M tok"
  if (n >= 1000) return (n / 1000).toFixed(1).replace(/\.0$/, "") + "K tok"
  return n + " tok"
}

function formatDetail(agent) {
  var parts = []
  if (agent.model) parts.push(agent.model)
  var tokens = formatTokens(agent.tokensOut)
  if (tokens) parts.push(tokens)
  if (agent.cost && agent.cost > 0) parts.push("$" + Number(agent.cost).toFixed(2))
  return parts.join(" · ")
}
