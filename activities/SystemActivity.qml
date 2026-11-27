import QtQuick

// Atualização do Omarchy em andamento (lock do omarchy-update). Agentes de IA
// rodando não viram atividade (estão quase sempre abertos e esconderiam o
// relógio): aparecem como selo no idle, ver Surface.qml.
QtObject {
  id: root
  property var engine: null
  property var service: null

  readonly property bool updating: service && service.probe ? Number(service.probe.upd || 0) === 1 : false
  property real updateSince: 0

  onUpdatingChanged: {
    if (!engine) return
    if (!updating) { engine.end("update"); return }
    updateSince = Date.now()
    engine.start({
      id: "update",
      label: service.t("update.title"),
      priority: 1,
      compact: {
        leading: { kind: "spinner", icon: "eclipse", tone: "gold" },
        trailing: { kind: "elapsed", since: updateSince, tone: "gold" }
      },
      minimal: { kind: "spinner", icon: "eclipse", tone: "gold" },
      expanded: {
        leading: { kind: "icon", icon: "update", tone: "gold" },
        title: service.t("update.title"),
        subtitle: service.t("update.subtitle"),
        trailing: { kind: "elapsed", since: updateSince, tone: "gold" }
      }
    })
  }
}
