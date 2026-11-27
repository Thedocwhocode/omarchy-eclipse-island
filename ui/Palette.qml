import QtQuick
import Quickshell.Io
import qs.Commons as Commons

// Cores do tema ativo que Commons.Color não expõe (ouro, vermelho vivo,
// osso escuro). Relê colors.toml quando o tema troca (Commons.Color muda).
QtObject {
  id: pal

  property var raw: ({})
  readonly property color accent: Commons.Color.accent
  readonly property color bone: Commons.Color.foreground
  readonly property color background: Commons.Color.background
  readonly property color urgent: Commons.Color.urgent
  readonly property color gold: pick("yellow", Commons.Color.accent)
  readonly property color glow: pick("bright_red", Commons.Color.urgent)
  readonly property color dim: pick("dark_foreground", Commons.Color.muted)
  readonly property color deep: pick("lighter_background", Commons.Color.background)
  readonly property color shell: pick("darker_background", "#000000")

  function pick(key, fallback) {
    var v = raw[key]
    return /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.test(v || "") ? v : fallback
  }

  function tone(name) {
    if (name === "gold") return gold
    if (name === "bone") return bone
    if (name === "dim") return dim
    if (name === "glow") return glow
    return accent
  }

  function parse(text) {
    var out = {}
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length && i < 200; i++) {
      var m = lines[i].match(/^\s*([a-z_]+)\s*=\s*"(#[0-9a-fA-F]{6,8})"/)
      if (m) out[m[1]] = m[2]
    }
    raw = out
  }

  property FileView file: FileView {
    path: Commons.Color.currentThemePath + "/colors.toml"
    printErrors: false
    onLoaded: pal.parse(text())
  }

  property Connections themeWatch: Connections {
    target: Commons.Color
    function onAccentChanged() { pal.file.reload() }
    function onBackgroundChanged() { pal.file.reload() }
  }
}
