import QtQuick
import Quickshell.Io

// Lembretes (omarchy-reminder, timers do systemd): contagem regressiva do
// próximo; a lista e "limpar" no expanded.
QtObject {
  id: root
  property var engine: null
  property var service: null
  property var reminders: []
  property real sampledAt: 0

  property Process proc: Process {
    command: ["omarchy-reminder", "show", "--json"]
    stdout: StdioCollector {
      onStreamFinished: {
        var data = null
        try { data = JSON.parse(text) } catch (e) { return }
        var list = Array.isArray(data && data.reminders) ? data.reminders.slice(0, 20) : []
        root.sampledAt = Date.now()
        root.reminders = list.filter(function(r) { return Number(r.remainingSeconds) >= 0 })
          .sort(function(a, b) { return Number(a.remainingSeconds) - Number(b.remainingSeconds) })
      }
    }
  }

  // Mais frequente perto do disparo, raro quando não há nada.
  property Timer poll: Timer {
    repeat: true
    running: true
    triggeredOnStart: true
    interval: root.reminders.length === 0 ? 20000
      : (Number(root.reminders[0].remainingSeconds) < 90 ? 3000 : 15000)
    onTriggered: if (!root.proc.running) root.proc.running = true
  }

  function label(r) {
    var m = String(r.message || r.label || "").slice(0, 120)
    return m !== "" ? m : service.t("reminder.title")
  }

  onRemindersChanged: {
    if (!engine) return
    if (reminders.length === 0) { engine.end("reminder"); return }
    var next = reminders[0]
    var until = sampledAt + Number(next.remainingSeconds) * 1000
    var rest = reminders.slice(1).map(function(r) { return String(r.atTime || "") + "  " + root.label(r) })
    engine.start({
      id: "reminder",
      label: label(next),
      priority: 1,
      group: "",
      compact: {
        leading: { kind: "icon", icon: "hourglass", tone: "gold" },
        trailing: { kind: "countdown", until: until, tone: "gold" }
      },
      minimal: { kind: "icon", icon: "hourglass", tone: "gold" },
      expanded: {
        leading: { kind: "icon", icon: "hourglass", tone: "gold" },
        title: label(next),
        subtitle: String(next.atTime || ""),
        trailing: { kind: "countdown", until: until, tone: "gold" },
        bottom: rest.length > 0 ? { kind: "list", items: rest } : null,
        controls: [{ label: service.t("reminder.clear"), icon: "close", tone: "bone",
          action: function() { service.run(["omarchy-reminder", "clear"]); engine.end("reminder"); root.proc.running = true } }]
      }
    })
  }
}
