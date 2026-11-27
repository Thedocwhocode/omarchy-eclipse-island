import QtQuick
import "Motion.js" as Motion

// Engine da ilha, portado do islandcn (lib/island): registro de atividades,
// prioridade, grupos, alertas e a escolha da apresentação. Não desenha nada;
// a superfície lê `presentation`, `primary`, `secondary` e `expandedActivity`.
//
// Uma atividade:
//   { id, label, priority, group, tone,
//     compact:  { leading: Slot, trailing: Slot },
//     minimal:  Slot,
//     expanded: { leading: Slot, title, subtitle, body, trailing: Slot, bottom: Bottom },
//     alert, onPress: function() }
// Slot e Bottom são descritores de dados (ver ui/Slot.qml e ui/Bottom.qml).
QtObject {
  id: engine

  property var activities: []
  property int _seq: 0

  // Quem está expandido por gesto (hover/clique) e quem está por alerta.
  property string expandedId: ""
  property bool expandedByPress: false
  // Fixada por clique: só fecha por gesto explícito (×, clique, botão do meio).
  property bool pinned: false
  // O ponteiro está sobre a ilha (a superfície informa); um alerta que vence
  // com o mouse em cima vira expansão normal em vez de sumir.
  property bool hovered: false
  property string alertId: ""
  // A ilha em idle também expande (data completa, DND, lembretes).
  property bool idleExpanded: false

  signal activityStarted(string id)
  signal activityEnded(string id)

  function _index(id) {
    for (var i = 0; i < activities.length; i++) if (activities[i].id === id) return i
    return -1
  }

  function get(id) {
    var i = _index(id)
    return i < 0 ? null : activities[i]
  }

  function _merge(base, changes) {
    var out = {}
    var k
    for (k in base) out[k] = base[k]
    for (k in changes) {
      var v = changes[k]
      // compact/expanded fazem merge parcial: slots omitidos mantêm o conteúdo.
      if ((k === "compact" || k === "expanded") && v && typeof v === "object" && base[k])
        out[k] = _merge(base[k], v)
      else out[k] = v
    }
    return out
  }

  function start(activity) {
    if (!activity || !activity.id) return null
    if (_index(activity.id) >= 0) {
      update(activity.id, activity)
      return handle(activity.id)
    }
    var a = _merge({ priority: 0, group: "", tone: "accent", label: activity.id }, activity)
    a.startedAt = Date.now()
    a.seq = ++_seq
    var next = activities.slice()
    next.push(a)
    activities = next
    activityStarted(a.id)
    if (a.alert) _raiseAlert(a.id)
    return handle(a.id)
  }

  function update(id, changes) {
    var i = _index(id)
    if (i < 0) return
    var next = activities.slice()
    next[i] = _merge(next[i], changes || {})
    activities = next
    if (changes && changes.alert) _raiseAlert(id)
  }

  function end(id) {
    var i = _index(id)
    if (i < 0) return
    var next = activities.slice()
    next.splice(i, 1)
    activities = next
    if (expandedId === id) expandedId = ""
    if (alertId === id) { alertId = ""; alertTimer.stop() }
    activityEnded(id)
  }

  function handle(id) {
    return {
      id: id,
      update: function(changes) { engine.update(id, changes) },
      end: function() { engine.end(id) }
    }
  }

  // expand("") abre a central (idle expandido) mesmo com atividades rodando.
  function expand(id, byPress) {
    if (byPress === true) pinned = true
    expandedByPress = byPress === true || expandedByPress
    if (id === undefined || id === null || id === "") {
      expandedId = ""
      idleExpanded = true
      return
    }
    if (_index(id) < 0) return
    idleExpanded = false
    expandedId = id
  }

  function collapse() {
    expandedId = ""
    expandedByPress = false
    idleExpanded = false
    pinned = false
    if (alertId !== "") { alertId = ""; alertTimer.stop() }
  }

  function togglePin() { pinned = !pinned; expandedByPress = pinned }

  function press(id) {
    var a = get(id)
    if (a && typeof a.onPress === "function") a.onPress()
    else if (expandedId === id) collapse()
    else expand(id, true)
  }

  function _raiseAlert(id) {
    // O conteúdo novo entra 0.12 s depois do início da expansão (alertContentDelay);
    // a superfície faz o crossfade, aqui só seguramos o alerta por alertHold.
    alertId = id
    alertTimer.restart()
  }

  property Timer alertTimer: Timer {
    interval: Motion.timing.alertHold
    onTriggered: {
      if (engine.hovered || engine.pinned) engine.expandedId = engine.alertId
      engine.alertId = ""
    }
  }

  // Atividades visíveis: maior prioridade primeiro, empate pela mais antiga.
  // De cada `group` aparece só a primeira iniciada, a menos que outra do grupo
  // esteja em alerta (handoff).
  readonly property var visibleActivities: {
    var sorted = activities.slice().sort(function(a, b) {
      if ((b.priority || 0) !== (a.priority || 0)) return (b.priority || 0) - (a.priority || 0)
      return a.seq - b.seq
    })
    var seenGroup = {}
    var out = []
    // Quem está em alerta ganha a vez dentro do grupo.
    for (var i = 0; i < sorted.length; i++) {
      var a = sorted[i]
      if (a.group && a.id === alertId) seenGroup[a.group] = a.id
    }
    for (var j = 0; j < sorted.length; j++) {
      var b = sorted[j]
      if (!b.group) { out.push(b); continue }
      if (seenGroup[b.group] === undefined) seenGroup[b.group] = b.id
      if (seenGroup[b.group] === b.id) out.push(b)
    }
    return out
  }

  readonly property var primary: visibleActivities.length > 0 ? visibleActivities[0] : null
  readonly property var secondary: visibleActivities.length > 1 ? visibleActivities[1] : null

  readonly property var expandedActivity: {
    var id = alertId !== "" ? alertId : (idleExpanded ? "" : expandedId)
    return id !== "" ? get(id) : null
  }

  readonly property string presentation: {
    if (expandedActivity || idleExpanded) return "expanded"
    if (visibleActivities.length === 0) return "idle"
    if (visibleActivities.length === 1) return "compact"
    return "split"
  }
}
