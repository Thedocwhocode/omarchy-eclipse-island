import QtQuick

// Gravação de tela (omarchy-capture-screenrecording): o sigilo pulsando e o
// tempo decorrido; parar direto da ilha. Maior prioridade de todas.
QtObject {
  id: root
  property var engine: null
  property var service: null

  readonly property real startedAt: service && service.probe ? Number(service.probe.rec || 0) * 1000 : 0
  readonly property bool recording: startedAt > 0

  function stop() {
    service.run(["omarchy-capture-screenrecording", "--stop-recording"])
    engine.collapse()
  }

  onRecordingChanged: {
    if (!engine) return
    if (!recording) { engine.end("recording"); service.playSound("notification"); return }
    engine.start({
      id: "recording",
      label: service.t("rec.title"),
      priority: 3,
      compact: {
        leading: { kind: "icon", icon: "sigil", tone: "glow", pulse: true },
        trailing: { kind: "elapsed", since: startedAt }
      },
      minimal: { kind: "icon", icon: "sigil", tone: "glow", pulse: true },
      expanded: {
        leading: { kind: "icon", icon: "sigil", tone: "glow", pulse: true },
        title: service.t("rec.title"),
        subtitle: service.t("rec.subtitle"),
        trailing: { kind: "elapsed", since: startedAt },
        controls: [{ label: service.t("rec.stop"), icon: "stop", tone: "accent", action: root.stop }]
      }
    })
  }
}
