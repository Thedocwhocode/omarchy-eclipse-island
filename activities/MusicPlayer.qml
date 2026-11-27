import QtQuick
import Quickshell
import Quickshell.Io

// Player local: lê a pasta de música do usuário (xdg-user-dir MUSIC,
// padrão ~/Music), toca pelo mpv sem vídeo e controla pelo socket IPC
// dele. O mpv-mpris publica a faixa no MPRIS, então a atividade de mídia
// (capa, barras, progresso) aparece sozinha.
QtObject {
  id: root
  property var service: null

  readonly property string socket: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/eclipse-island-mpv.sock"
  property string musicDir: (Quickshell.env("HOME") || "") + "/Music"
  property var tracks: []          // [{ path, title, folder }]
  property int current: -1
  property bool paused: false
  property bool shuffle: false
  property bool scanning: false
  readonly property bool active: mpv.running

  function titleOf(path) {
    var name = String(path).split("/").pop()
    return name.replace(/\.[A-Za-z0-9]{2,5}$/, "").replace(/[_]+/g, " ").slice(0, 120)
  }
  function folderOf(path) {
    var rel = String(path).slice(musicDir.length + 1).split("/")
    return rel.length > 1 ? rel[rel.length - 2].slice(0, 60) : ""
  }

  // ---- biblioteca
  property Process dirProc: Process {
    command: ["xdg-user-dir", "MUSIC"]
    stdout: StdioCollector {
      onStreamFinished: {
        var d = String(text || "").trim()
        if (d !== "" && d.indexOf("\n") < 0) root.musicDir = d
        root.scanProc.running = true
      }
    }
  }
  property Process scanProc: Process {
    command: ["find", "-L", root.musicDir, "-maxdepth", "4", "-type", "f", "(",
      "-iname", "*.mp3", "-o", "-iname", "*.flac", "-o", "-iname", "*.opus", "-o", "-iname", "*.ogg",
      "-o", "-iname", "*.m4a", "-o", "-iname", "*.wav", "-o", "-iname", "*.aac", ")"]
    onRunningChanged: root.scanning = running
    stdout: StdioCollector {
      onStreamFinished: {
        var paths = String(text || "").split("\n").filter(function(p) { return p !== "" }).slice(0, 1000).sort()
        root.tracks = paths.map(function(p) { return { path: p, title: root.titleOf(p), folder: root.folderOf(p) } })
      }
    }
  }
  function rescan() { if (!dirProc.running && !scanProc.running) dirProc.running = true }
  Component.onCompleted: rescan()

  // ---- reprodução (um mpv por vez, dono desta instância)
  property Process mpv: Process {
    onRunningChanged: if (!running) { root.current = -1; root.paused = false }
  }
  property int pendingStart: -1
  property Timer restart: Timer {
    interval: 120
    onTriggered: {
      var files = root.tracks.map(function(t) { return t.path })
      root.mpv.command = ["mpv", "--no-video", "--no-terminal", "--force-window=no", "--idle=no",
        "--input-ipc-server=" + root.socket, "--playlist-start=" + root.pendingStart,
        root.shuffle ? "--shuffle" : "--no-shuffle", "--title=eclipse-island", "--"].concat(files)
      root.current = root.pendingStart
      root.paused = false
      root.mpv.running = true
    }
  }

  function play(index) {
    if (tracks.length === 0) return
    pendingStart = Math.max(0, Math.min(tracks.length - 1, index))
    if (mpv.running) mpv.running = false
    restart.restart()
  }
  function playAll(randomly) {
    shuffle = randomly === true
    play(shuffle ? Math.floor(Math.random() * Math.max(1, tracks.length)) : 0)
  }

  // Comandos fixos para o socket (nada de texto do usuário vai para o shell).
  function send(json) {
    if (!mpv.running) return
    Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | socat - \"$2\" >/dev/null 2>&1", "island-mpv", json, socket])
  }
  function togglePause() {
    if (!mpv.running) { playAll(false); return }
    paused = !paused
    send('{"command":["cycle","pause"]}')
  }
  function next() { send('{"command":["playlist-next","force"]}'); posSoon.restart() }
  function prev() { send('{"command":["playlist-prev","force"]}'); posSoon.restart() }
  function stop() { mpv.running = false }
  function toggleShuffle() {
    shuffle = !shuffle
    send(shuffle ? '{"command":["playlist-shuffle"]}' : '{"command":["playlist-unshuffle"]}')
  }
  function openFolder() { Quickshell.execDetached(["xdg-open", musicDir]) }

  // Faixa atual (para destacar na lista): pergunta ao mpv enquanto toca.
  property Process posProc: Process {
    command: ["sh", "-c", "printf '%s\\n' '{\"command\":[\"get_property\",\"path\"]}' '{\"command\":[\"get_property\",\"pause\"]}' | socat -t 0.3 - \"$1\" 2>/dev/null", "island-mpv", root.socket]
    stdout: StdioCollector {
      onStreamFinished: {
        var lines = String(text || "").split("\n")
        for (var i = 0; i < lines.length && i < 10; i++) {
          var r
          try { r = JSON.parse(lines[i]) } catch (e) { continue }
          if (typeof r.data === "string") {
            for (var j = 0; j < root.tracks.length; j++) if (root.tracks[j].path === r.data) { root.current = j; break }
          } else if (typeof r.data === "boolean") root.paused = r.data
        }
      }
    }
  }
  property Timer posTick: Timer {
    interval: 2000
    repeat: true
    running: root.mpv.running
    onTriggered: if (!root.posProc.running) root.posProc.running = true
  }
  property Timer posSoon: Timer { interval: 350; onTriggered: if (!root.posProc.running) root.posProc.running = true }
}
