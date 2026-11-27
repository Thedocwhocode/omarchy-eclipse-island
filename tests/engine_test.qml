import QtQuick
import "../engine"

// Testes do engine (prioridade, split, grupos, alertas, merge parcial).
// Rodar: QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qml tests/engine_test.qml
Item {
  id: t
  property int failures: 0
  function check(cond, msg) { if (!cond) { failures++; console.warn("FAIL: " + msg) } else console.warn("ok   " + msg) }

  Engine { id: e }

  Component.onCompleted: {
    check(e.presentation === "idle", "sem atividades = idle")

    var media = e.start({ id: "media", priority: 1, compact: { leading: { kind: "art" }, trailing: { kind: "bars" } } })
    check(e.presentation === "compact", "uma atividade = compact")

    e.start({ id: "recording", priority: 3, compact: { leading: { kind: "icon" } } })
    check(e.presentation === "split", "duas atividades = split")
    check(e.primary.id === "recording" && e.secondary.id === "media", "maior prioridade fica no pill")

    e.start({ id: "late", priority: 3 })
    check(e.primary.id === "recording", "empate de prioridade: a mais antiga ganha")
    e.end("late")

    media.update({ compact: { trailing: { kind: "text", text: "x" } } })
    var m = e.get("media")
    check(m.compact.leading.kind === "art" && m.compact.trailing.kind === "text", "update faz merge parcial dos slots")

    e.start({ id: "n1", group: "notify" })
    e.start({ id: "n2", group: "notify" })
    var ids = e.visibleActivities.map(function(a) { return a.id })
    check(ids.indexOf("n1") >= 0 && ids.indexOf("n2") < 0, "grupo mostra só a primeira")
    e.update("n2", { alert: true })
    ids = e.visibleActivities.map(function(a) { return a.id })
    check(ids.indexOf("n2") >= 0 && ids.indexOf("n1") < 0, "alerta faz handoff dentro do grupo")
    check(e.presentation === "expanded" && e.expandedActivity.id === "n2", "alerta expande")
    e.alertTimer.stop(); e.alertId = ""
    e.end("n1"); e.end("n2")

    e.expand("media", true)
    check(e.presentation === "expanded" && e.expandedByPress, "expand por clique")
    e.collapse()
    check(e.presentation === "split", "collapse volta ao split")

    e.end("recording"); e.end("media")
    check(e.presentation === "idle", "fim de tudo = idle")
    e.expand("")
    check(e.presentation === "expanded" && e.idleExpanded, "idle também expande (central)")
    e.collapse()

    var x = e.start({ id: "evil", compact: { trailing: { kind: "text", text: "<img src=x>" } } })
    check(e.get("evil").compact.trailing.text === "<img src=x>", "texto chega cru (a superfície usa PlainText)")
    x.end()

    console.warn(failures === 0 ? "TODOS OS TESTES PASSARAM" : failures + " FALHA(S)")
    Qt.exit(failures === 0 ? 0 : 1)
  }
}
