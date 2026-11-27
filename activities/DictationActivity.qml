import QtQuick
import Quickshell.Services.SystemTray

// Ditado do Superwhisper, lido do item de bandeja dele (o frame do ícone diz
// o estado): gravando = mic + barras; processando = mic + eclipse girando.
QtObject {
  id: root
  property var engine: null
  property var service: null

  readonly property var item: {
    var items = SystemTray.items ? SystemTray.items.values : []
    for (var i = 0; i < items.length; i++) if (String(items[i].id) === "superwhisper") return items[i]
    return null
  }
  readonly property string frame: item ? String(item.icon || "").split("/").pop().split("-")[0] : ""
  readonly property string state: frame === "IconRecording" ? "recording" : frame === "IconWorking" ? "working" : ""

  onStateChanged: {
    if (!engine) return
    if (state === "") { engine.end("dictation"); return }
    var rec = state === "recording"
    engine.start({
      id: "dictation",
      label: service.t(rec ? "dictation.recording" : "dictation.working"),
      priority: 2,
      compact: {
        leading: { kind: "icon", icon: "mic", tone: rec ? "glow" : "gold", pulse: rec },
        trailing: rec ? { kind: "bars", active: true, tone: "glow" } : { kind: "spinner", icon: "eclipse", tone: "gold" }
      },
      minimal: { kind: "icon", icon: "mic", tone: rec ? "glow" : "gold", pulse: rec },
      expanded: {
        leading: { kind: "icon", icon: "mic", tone: rec ? "glow" : "gold" },
        title: service.t(rec ? "dictation.recording" : "dictation.working"),
        subtitle: "Superwhisper",
        trailing: rec ? { kind: "bars", active: true, tone: "glow" } : { kind: "spinner", icon: "eclipse", tone: "gold" }
      }
    })
  }
}
