import QtQuick
import Quickshell.Services.Pipewire

// Volume (opcional, `volumeOsd: true`): alerta curto com o nível quando o
// volume ou o mudo da saída padrão mudam. Desligado por padrão porque o OSD
// do Omarchy já mostra o mesmo.
QtObject {
  id: root
  property var engine: null
  property var service: null

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property real volume: sink && sink.audio ? Number(sink.audio.volume || 0) : 0
  readonly property bool muted: sink && sink.audio ? sink.audio.muted === true : false
  property bool armed: false

  property PwObjectTracker tracker: PwObjectTracker { objects: root.sink ? [root.sink] : [] }
  property Timer arm: Timer { interval: 1500; running: true; onTriggered: root.armed = true }
  property Timer hide: Timer { interval: 1600; onTriggered: root.engine.end("volume") }

  function icon() {
    if (muted || volume <= 0.001) return "volume-mute"
    return volume < 0.34 ? "volume-1" : volume < 0.67 ? "volume-2" : "volume-3"
  }

  function show() {
    if (!armed || !engine || !service || !service.volumeOsd) return
    var pct = Math.round(volume * 100)
    engine.start({
      id: "volume", label: pct + "%", priority: 5, group: "osd",
      compact: { leading: { kind: "icon", icon: icon(), tone: muted ? "dim" : "bone" },
                 trailing: { kind: "ring", value: muted ? 0 : volume, tone: "accent" } }
    })
    hide.restart()
  }
  onVolumeChanged: show()
  onMutedChanged: show()
}
