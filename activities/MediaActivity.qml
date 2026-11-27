import QtQuick
import Quickshell.Services.Mpris

// Música (MPRIS): capa + barras no compact; título, artista, progresso e
// controles no expanded. Pausada, fica 30 s e sai.
QtObject {
  id: root
  property var engine: null
  property var service: null

  readonly property var players: Mpris.players ? Mpris.players.values : []
  property string lastKey: ""

  function isProxy(p) {
    var d = String(p && p.dbusName || "").toLowerCase()
    return d.indexOf("playerctld") !== -1 || String(p && p.desktopEntry || "").toLowerCase() === "playerctld"
  }
  function key(p) { return p ? String(p.dbusName || p.identity || "") : "" }
  function hasTrack(p) { return p && (p.trackTitle || p.trackArtist) }

  readonly property var player: {
    var playing = null, remembered = null
    for (var i = 0; i < players.length; i++) {
      var p = players[i]
      if (!p || isProxy(p) || !hasTrack(p)) continue
      if (p.isPlaying && !playing) playing = p
      if (key(p) === lastKey) remembered = p
    }
    return playing || remembered
  }
  // Fora da avaliação do binding (senão "player" relê lastKey e entra em loop).
  onPlayerChanged: Qt.callLater(function() { if (root.player && root.key(root.player) !== root.lastKey) root.lastKey = root.key(root.player) })

  readonly property bool playing: player ? player.isPlaying === true : false
  readonly property string title: player ? String(player.trackTitle || "") : ""
  readonly property string artist: player ? String(player.trackArtist || "") : ""
  readonly property string art: player ? String(player.trackArtUrl || "") : ""
  readonly property real length: player && player.lengthSupported ? Number(player.length || 0) : 0
  property real position: 0

  function fmt(s) {
    s = Math.max(0, Math.floor(s))
    var m = Math.floor(s / 60), r = s % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }

  // O MPRIS não empurra a posição; amostra só enquanto a ilha está expandida nela.
  property Timer positionTick: Timer {
    interval: 1000
    repeat: true
    running: root.player !== null && root.engine && root.engine.expandedActivity && root.engine.expandedActivity.id === "media"
    triggeredOnStart: true
    onTriggered: {
      if (!root.player) return
      if (root.player.positionSupported) root.player.positionChanged()
      root.position = Number(root.player.position || 0)
    }
  }

  // Pausada há 30 s: sai da ilha.
  property Timer pausedGrace: Timer {
    interval: 30000
    onTriggered: if (!root.playing && root.engine) root.engine.end("media")
  }

  readonly property var spec: {
    if (!player || !hasTrack(player)) return null
    var p = player
    return {
      id: "media",
      label: title,
      priority: 1,
      compact: {
        leading: { kind: "art", url: art, icon: "note" },
        trailing: { kind: "bars", active: playing, tone: "accent" }
      },
      minimal: { kind: "art", url: art, icon: "note" },
      expanded: {
        leading: { kind: "art", url: art, icon: "note" },
        title: title,
        subtitle: artist !== "" ? artist : String(p.identity || ""),
        trailing: { kind: "bars", active: playing, tone: "accent" },
        bottom: length > 0 ? { kind: "progress", value: position / length, left: fmt(position), right: fmt(length) } : null,
        controlsCentered: true,
        controls: [
          { icon: "prev", tone: "bone", action: function() { if (p.canGoPrevious) p.previous() } },
          { icon: playing ? "pause" : "play", tone: "accent", action: function() { if (p.canTogglePlaying) p.togglePlaying() } },
          { icon: "next", tone: "bone", action: function() { if (p.canGoNext) p.next() } }
        ]
      },
      onPress: null
    }
  }

  onSpecChanged: {
    if (!engine) return
    if (spec) {
      if (engine.get("media")) engine.update("media", spec)
      else if (playing) engine.start(spec)
    } else engine.end("media")
  }
  onPlayingChanged: {
    if (playing) { pausedGrace.stop(); if (spec && engine && !engine.get("media")) engine.start(spec) }
    else pausedGrace.restart()
  }
}
