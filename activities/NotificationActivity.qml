import QtQuick
import Quickshell.Io

// Notificações vindas do live.json do daemon do shell (a ilha não pode ser
// um segundo servidor D-Bus). O WhatsApp Web é o "mobile": alerta de 6 s,
// depois fica compacto com a contagem até ser aberto. Chamadas viram alerta
// de chamada. As demais só aparecem com `mirrorNotifications: true`.
QtObject {
  id: root
  property var engine: null
  property var service: null

  property var seen: ({})
  property bool primed: false
  property int unread: 0
  property string lastContact: ""

  readonly property string waUrl: "https://web.whatsapp.com/"

  function matchesWhatsapp(n) {
    var re
    try { re = new RegExp(service.whatsappMatch, "i") } catch (e) { re = /whatsapp/i }
    return re.test(String(n.app || "")) || re.test(String(n.source || "")) || re.test(String(n.appIcon || ""))
      || re.test(String(n.summary || "")) || re.test(String(n.groupKey || ""))
  }
  function isCall(n) {
    return /\b(chamada|ligação|ligando|call|calling|videochamada)\b/i.test(String(n.summary || "") + " " + String(n.body || ""))
  }
  function clean(s, max) {
    return String(s || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim().slice(0, max)
  }

  function openWhatsapp() {
    service.run(["omarchy-launch-or-focus-webapp", "web.whatsapp.com", waUrl])
    unread = 0
    engine.end("whatsapp")
    engine.end("call")
  }

  function onWhatsapp(n) {
    var contact = clean(n.summary, 60) || "WhatsApp"
    var body = clean(n.body, 300)
    if (isCall(n)) {
      service.playSound("notification")
      engine.start({
        id: "call", label: contact, priority: 4, alert: true,
        compact: { leading: { kind: "icon", icon: "phone", tone: "accent", pulse: true },
                   trailing: { kind: "text", text: contact, bold: true } },
        minimal: { kind: "icon", icon: "phone", tone: "accent", pulse: true },
        expanded: {
          leading: { kind: "icon", icon: "phone", tone: "accent", pulse: true },
          title: contact, subtitle: service.t("wa.call"), body: body,
          controls: [{ label: service.t("wa.answer"), icon: "phone", tone: "accent", action: root.openWhatsapp },
                     { label: service.t("dismiss"), icon: "close", tone: "bone", action: function() { root.engine.end("call") } }]
        }
      })
      callEnd.restart()
      return
    }
    unread += 1
    lastContact = contact
    service.playSound("notification")
    engine.start({
      id: "whatsapp", label: "WhatsApp", priority: 2, alert: true,
      compact: { leading: { kind: "icon", icon: "whatsapp", tone: "accent" },
                 trailing: unread > 1 ? { kind: "text", text: String(unread), bold: true }
                                      : { kind: "text", text: contact, bold: true } },
      minimal: { kind: "count", icon: "whatsapp", n: unread, tone: "accent" },
      expanded: {
        leading: { kind: "icon", icon: "whatsapp", tone: "accent" },
        title: contact,
        subtitle: unread > 1 ? service.t("wa.unread").arg(unread) : "WhatsApp",
        body: body,
        controls: [{ label: service.t("open"), icon: "open", tone: "accent", action: root.openWhatsapp },
                   { label: service.t("dismiss"), icon: "close", tone: "bone",
                     action: function() { root.unread = 0; root.engine.end("whatsapp") } }]
      },
      onPress: root.openWhatsapp
    })
  }

  function onOther(n) {
    if (!service.mirrorNotifications) return
    var title = clean(n.summary, 80)
    if (title === "") return
    engine.start({
      id: "notify", label: title, priority: 0, group: "notify", alert: true,
      compact: { leading: { kind: "icon", icon: "eclipse-ring", tone: n.urgency === 2 ? "glow" : "accent" },
                 trailing: { kind: "text", text: clean(n.app, 24) } },
      expanded: {
        leading: { kind: "icon", icon: "eclipse", tone: n.urgency === 2 ? "glow" : "accent" },
        title: title, subtitle: clean(n.app, 40), body: clean(n.body, 300),
        controls: [{ label: service.t("dismiss"), icon: "close", tone: "bone", action: function() { root.engine.end("notify") } }]
      }
    })
    notifyEnd.restart()
  }

  property Timer callEnd: Timer { interval: 45000; onTriggered: root.engine.end("call") }
  property Timer notifyEnd: Timer { interval: 6600; onTriggered: root.engine.end("notify") }

  function ingest(text) {
    var list
    try { list = JSON.parse(text) } catch (e) { return }
    if (!Array.isArray(list)) return
    list = list.slice(0, 50)
    var next = {}
    for (var i = 0; i < list.length; i++) {
      var n = list[i]
      if (!n || typeof n.key !== "string") continue
      next[n.key] = true
      if (!primed || seen[n.key]) continue
      if (matchesWhatsapp(n)) onWhatsapp(n)
      else onOther(n)
    }
    // Mantém as chaves vistas recentes para não reapresentar.
    for (var k in seen) if (Object.keys(next).length < 200) next[k] = true
    seen = next
    primed = true
  }

  property FileView live: FileView {
    path: root.service ? root.service.stateDir + "/notifications/live.json" : ""
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.ingest(text())
  }
}
