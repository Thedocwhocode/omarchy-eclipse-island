import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import "../engine"
import "../engine/Motion.js" as Motion

// A ilha de uma tela. Uma camada fixa (namespace eclipse-island), centrada no
// topo e por cima da barra; a máscara restringe o clique à forma, o resto
// passa direto. A forma muda de tamanho por molas (Spring.qml) com os
// números do islandcn; o buffer da janela nunca é realocado.
PanelWindow {
  id: win

  required property var modelData
  property var service: null
  readonly property var engine: service ? service.engine : null
  readonly property var pal: service ? service.pal : null

  screen: modelData
  color: "transparent"
  WlrLayershell.namespace: "eclipse-island"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Ignore
  anchors.top: true
  implicitWidth: 580
  implicitHeight: barSize + 380

  // Some em tela cheia de verdade, a menos que haja um alerta.
  property int hyprRevision: 0
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var n = event && event.name ? String(event.name) : ""
      if (n === "fullscreen" || n === "workspace" || n === "workspacev2" || n === "activewindowv2" || n === "closewindow")
        win.hyprRevision++
    }
  }
  readonly property bool fullscreen: {
    var r = hyprRevision
    var monitor = Hyprland.monitorFor(modelData)
    var ws = monitor ? monitor.activeWorkspace : null
    if (!ws || !ws.hasFullscreen) return false
    var wins = ws.toplevels ? ws.toplevels.values : []
    for (var i = 0; i < wins.length; i++)
      if ((Number((wins[i].lastIpcObject || {}).fullscreen) & 2) !== 0) return true
    return false
  }
  visible: !fullscreen || (engine && engine.alertId !== "")

  // ------------------------------------------------------------ geometria
  readonly property bool barShown: service && service.barVisible
  readonly property int barSize: service ? service.barSizeFor(modelData) : Style.bar.sizeHorizontal
  readonly property real compactH: Math.max(20, barSize - 4)
  readonly property real topY: barShown ? Math.round((barSize - compactH) / 2) : 4
  readonly property real f: compactH / 36.85            // escala islandcn pt -> px
  readonly property real padX: Math.round(14 * f)
  readonly property real gap: Math.round(16 * f)
  readonly property real slotSize: Math.round(compactH * 0.72)
  readonly property bool instant: Style.duration(100) === 0
  readonly property string fontFamily: service && service.fontFamily !== "" ? service.fontFamily : Style.font.family

  readonly property string presentation: engine ? engine.presentation : "idle"
  readonly property var primary: engine ? engine.primary : null
  readonly property var secondary: engine ? engine.secondary : null
  readonly property var expandedActivity: engine ? engine.expandedActivity : null
  readonly property var shown: presentation === "expanded" ? null : primary

  // Aba visível: alerta e atividade expandida mandam; senão, a escolhida.
  readonly property string currentView: (engine && engine.alertId !== "") || (expandedActivity && engine && !engine.idleExpanded)
    ? "activity" : (service ? (service.view === "activity" ? "center" : service.view) : "center")
  readonly property var currentSpec: currentView === "activity" && expandedActivity ? (expandedActivity.expanded || {})
    : currentView === "music" ? (service ? service.musicExpanded : {})
    : (service ? service.idleExpanded : {})
  readonly property var tabModel: {
    var list = []
    if (primary) {
      var lead = primary.compact && primary.compact.leading && primary.compact.leading.icon ? primary.compact.leading.icon : "eclipse-ring"
      list.push({ view: "activity", icon: lead, label: service ? service.t("tab.activity") : "Now" })
    }
    list.push({ view: "center", icon: "eclipse", label: service ? service.t("tab.center") : "Controls" })
    list.push({ view: "music", icon: "note", label: service ? service.t("tab.music") : "Music" })
    return list
  }

  // Regra de balanço do islandcn: com conteúdo dos dois lados, o lado menor
  // cresce até 0.7475 do maior.
  function balanced(l, t) {
    if (l <= 0 || t <= 0) return [l, t]
    var m = Math.max(l, t)
    return [Math.max(l, m * 0.7475), Math.max(t, m * 0.7475)]
  }

  readonly property var compactSides: balanced(leadMeasure.implicitWidth, trailMeasure.implicitWidth)
  readonly property real compactW: Math.max(compactH * 2.6,
    padX * 2 + compactSides[0] + compactSides[1] + (compactSides[0] > 0 && compactSides[1] > 0 ? gap : 0))
  readonly property real idleW: Math.max(compactH * 4, padX * 2 + idleRow.implicitWidth)
  readonly property real capsuleW: secondary ? Math.max(Math.round(62.18 * f), padX * 1.4 + capsuleRow.implicitWidth) : 0
  readonly property real capsuleGap: Math.round(7.82 * f)
  readonly property bool tall: !!(currentSpec && currentSpec.tall === true)
  readonly property real expandedW: Math.min(implicitWidth - 24, Math.max(tall ? 548 : 374, compactW))
  readonly property real expandedH: Math.max(84, Math.min((tall ? 340 : 180) + barSize, expandedColumn.implicitHeight))

  readonly property real targetW: presentation === "expanded" ? expandedW
    : presentation === "idle" ? idleW : compactW
  readonly property real targetH: presentation === "expanded" ? expandedH : compactH
  readonly property real targetR: presentation === "expanded" ? Math.min(40, expandedH / 2) : compactH / 2
  // Pill + cápsula ficam centrados como grupo na tela.
  readonly property real span: presentation === "split" ? compactW + capsuleGap + capsuleW : targetW
  readonly property real targetX: (width - span) / 2

  // Largura que o placeholder na barra reserva (o mesmo em todas as telas).
  onSpanChanged: publishSpan()
  function publishSpan() {
    if (!service) return
    var s = presentation === "expanded" ? (secondary ? compactW + capsuleGap + capsuleW : (primary ? compactW : idleW)) : span
    service.reportSpan(Math.ceil(s))
  }

  // ------------------------------------------------------------- molas
  property string lastPresentation: "idle"
  property var motion: Motion.springs.resize
  onPresentationChanged: {
    var t = Motion.transitionFor(lastPresentation, presentation, engine && engine.expandedByPress)
    motion = Motion.springs[t] || Motion.springs.resize
    lastPresentation = presentation
    swap.restart()
    publishSpan()
  }
  readonly property var motionH: presentation === "expanded" ? Motion.springs.expandH
    : (lastPresentation === "expanded" ? Motion.springs.collapseH : motion)

  Spring { id: wS; target: win.targetW; response: win.motion.response; dampingFraction: win.motion.damping; instant: win.instant }
  Spring { id: hS; target: win.targetH; response: win.motionH.response; dampingFraction: win.motionH.damping; instant: win.instant }
  Spring { id: rS; target: win.targetR; response: win.motionH.response; dampingFraction: win.motionH.damping; instant: win.instant }
  Spring { id: xS; target: win.targetX; response: win.motion.response; dampingFraction: win.motion.damping; instant: win.instant }
  Spring {
    id: capS
    target: win.presentation === "split" ? win.capsuleW : 0
    response: win.presentation === "split" ? Motion.springs.split.response : Motion.springs.unsplit.response
    dampingFraction: win.presentation === "split" ? Motion.springs.split.damping : Motion.springs.unsplit.damping
    instant: win.instant
  }

  // Troca de conteúdo: some rápido, volta com leve escala (crossfade do islandcn).
  property real contentOpacity: 1
  property real contentScale: 1
  SequentialAnimation {
    id: swap
    NumberAnimation { target: win; property: "contentOpacity"; to: 0; duration: Style.duration(70) }
    PauseAnimation { duration: win.presentation === "expanded" ? Style.duration(Motion.timing.alertContentDelay) : 0 }
    ParallelAnimation {
      NumberAnimation { target: win; property: "contentOpacity"; to: 1; duration: Style.duration(180); easing.type: Easing.OutCubic }
      NumberAnimation { target: win; property: "contentScale"; from: 0.96; to: 1; duration: Style.duration(180); easing.bezierCurve: Style.easeOut; easing.type: Easing.Bezier }
    }
  }

  // --------------------------------------------------------- medidores
  // Instâncias invisíveis que medem o conteúdo compacto antes de desenhar.
  Slot { id: leadMeasure; visible: false; spec: win.primary && win.primary.compact ? win.primary.compact.leading : null; pal: win.pal; size: win.slotSize; fontFamily: win.fontFamily; maxTextWidth: 150 }
  Slot { id: trailMeasure; visible: false; spec: win.primary && win.primary.compact ? win.primary.compact.trailing : null; pal: win.pal; size: win.slotSize; fontFamily: win.fontFamily; maxTextWidth: 150 }

  mask: Region {
    item: shape
    Region { item: capsule }
  }

  // --------------------------------------------------------------- forma
  Rectangle {
    id: shape
    x: xS.value
    y: win.topY
    width: Math.max(1, wS.value)
    height: Math.max(1, hS.value)
    radius: Math.max(0, Math.min(rS.value, height / 2, width / 2))
    color: win.pal ? win.pal.shell : "black"
    border.width: 1
    border.color: !win.pal ? "red" : (win.engine && win.engine.pinned && win.presentation === "expanded") ? win.pal.gold
      : Qt.rgba(win.pal.accent.r, win.pal.accent.g, win.pal.accent.b, win.presentation === "expanded" ? 0.6 : 0.42)
    clip: true

    // Glow de sangue só no expanded (o islandcn só projeta sombra ali).
    layer.enabled: win.presentation === "expanded" || hS.value > win.compactH + 2
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: win.pal ? win.pal.glow : "red"
      shadowOpacity: Math.max(0, Math.min(0.55, (hS.value - win.compactH) / 120))
      shadowBlur: 0.9
      shadowVerticalOffset: 2
      autoPaddingEnabled: true
    }

    // Fundo do expanded: textura dithered do eclipse e a corona em loop.
    Image {
      id: texture
      anchors.fill: parent
      source: Qt.resolvedUrl("../assets/textures/eclipse-dither.png")
      fillMode: Image.PreserveAspectCrop
      opacity: win.presentation === "expanded" ? (win.tall ? 0.18 : 0.28) : 0
      visible: opacity > 0 && status === Image.Ready
      asynchronous: true
      Behavior on opacity { NumberAnimation { duration: Style.duration(220) } }
    }
    // A corona animada fica exatamente sobre a eclipse da textura
    // (centro 598,113 e raio ~68 no PNG de 760x250), então as duas viram uma.
    readonly property real texScale: Math.max(width / 760, height / 250)
    AnimatedImage {
      id: corona
      readonly property real cx: (parent.width - 760 * parent.texScale) / 2 + 598 * parent.texScale
      readonly property real cy: (parent.height - 250 * parent.texScale) / 2 + 113 * parent.texScale
      width: (2 * 68 * parent.texScale) / 0.49
      height: width
      x: cx - width / 2
      y: cy - height / 2
      source: win.presentation === "expanded" ? Qt.resolvedUrl("../assets/motion/corona.webp") : ""
      playing: visible && Style.duration(100) > 0
      opacity: win.presentation === "expanded" ? (win.tall ? 0.4 : 0.85) : 0
      visible: opacity > 0 && status === AnimatedImage.Ready
      asynchronous: true
      Behavior on opacity { NumberAnimation { duration: Style.duration(260) } }
    }

    // ---- idle: relógio
    Row {
      id: idleRow
      anchors.centerIn: parent
      spacing: Math.round(8 * win.f + 2)
      visible: win.presentation === "idle"
      opacity: win.contentOpacity
      scale: win.contentScale
      Icon {
        name: "eclipse-ring"
        size: Math.round(win.slotSize * 0.82)
        color: win.pal ? win.pal.accent : "red"
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        textFormat: Text.PlainText
        text: win.service ? win.service.clockText : ""
        color: win.pal ? win.pal.bone : "white"
        font.family: win.fontFamily
        font.pixelSize: Style.font.body
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
      }
      Row {
        visible: win.service && win.service.weather !== null
        spacing: 3
        anchors.verticalCenter: parent.verticalCenter
        Icon {
          name: win.service && win.service.weather ? win.service.weatherIcon(win.service.weather.code) : ""
          size: Math.round(win.slotSize * 0.8)
          color: win.pal ? win.pal.bone : "white"
          anchors.verticalCenter: parent.verticalCenter
        }
        Text {
          textFormat: Text.PlainText
          text: win.service && win.service.weather ? win.service.weather.temp + "°" : ""
          color: win.pal ? win.pal.bone : "white"
          font.family: win.fontFamily
          font.pixelSize: Style.font.bodySmall
          anchors.verticalCenter: parent.verticalCenter
        }
      }
      Repeater {
        model: win.service ? [
          { on: win.service.awakeShown, icon: "eye" },
          { on: win.service.sudoShown, icon: "key" },
          { on: win.service.nightShown, icon: "nightlight" },
          { on: win.service.updateAvailable, icon: "update" }
        ].filter(function(b) { return b.on }) : []
        Icon {
          required property var modelData
          name: modelData.icon
          size: Math.round(win.slotSize * 0.72)
          color: win.pal ? win.pal.gold : "gold"
          anchors.verticalCenter: parent.verticalCenter
        }
      }
      Row {
        visible: win.service && win.service.agentsCount > 0
        spacing: 3
        anchors.verticalCenter: parent.verticalCenter
        Icon {
          name: "egg"
          size: Math.round(win.slotSize * 0.78)
          color: win.pal ? win.pal.gold : "gold"
          anchors.verticalCenter: parent.verticalCenter
        }
        Text {
          textFormat: Text.PlainText
          text: win.service ? String(win.service.agentsCount) : ""
          color: win.pal ? win.pal.gold : "gold"
          font.family: win.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter
        }
      }
      Rectangle {
        visible: !!(win.service && win.service.dndShown)
        width: 6; height: 6; radius: 3
        color: win.pal ? win.pal.gold : "gold"
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    // ---- compact / split (pill principal)
    Item {
      anchors.fill: parent
      visible: win.presentation === "compact" || win.presentation === "split"
      opacity: win.contentOpacity
      scale: win.contentScale
      Slot {
        anchors.left: parent.left
        anchors.leftMargin: win.padX
        anchors.verticalCenter: parent.verticalCenter
        spec: win.shown && win.shown.compact ? win.shown.compact.leading : null
        pal: win.pal
        size: win.slotSize
        fontFamily: win.fontFamily
        maxTextWidth: 150
      }
      Slot {
        anchors.right: parent.right
        anchors.rightMargin: win.padX
        anchors.verticalCenter: parent.verticalCenter
        spec: win.shown && win.shown.compact ? win.shown.compact.trailing : null
        pal: win.pal
        size: win.slotSize
        fontFamily: win.fontFamily
        maxTextWidth: 150
      }
    }

    // ---- expanded: abas no topo + conteúdo da aba
    Column {
      id: expandedColumn
      width: win.expandedW
      visible: win.presentation === "expanded"
      opacity: win.contentOpacity
      scale: win.contentScale
      topPadding: 10

      Row {
        id: tabs
        x: 16
        width: win.expandedW - 32
        height: 26
        spacing: 6

        Repeater {
          model: win.tabModel
          Rectangle {
            id: tab
            required property var modelData
            readonly property bool selected: win.currentView === modelData.view
            height: 24
            width: tabRow.implicitWidth + 18
            radius: 12
            color: tabMouse.pressed ? Qt.rgba(win.pal.accent.r, win.pal.accent.g, win.pal.accent.b, 0.4)
              : selected ? Qt.rgba(win.pal.accent.r, win.pal.accent.g, win.pal.accent.b, 0.22)
              : tabMouse.containsMouse ? Qt.rgba(win.pal.bone.r, win.pal.bone.g, win.pal.bone.b, 0.08) : "transparent"
            border.width: selected ? 1 : 0
            border.color: Qt.rgba(win.pal.accent.r, win.pal.accent.g, win.pal.accent.b, 0.7)
            Row {
              id: tabRow
              anchors.centerIn: parent
              spacing: 5
              Icon { name: tab.modelData.icon; size: 13; color: tab.selected ? win.pal.accent : win.pal.bone; anchors.verticalCenter: parent.verticalCenter }
              Text {
                textFormat: Text.PlainText
                text: tab.modelData.label
                color: tab.selected ? win.pal.bone : win.pal.dim
                font.family: win.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: tab.selected
                anchors.verticalCenter: parent.verticalCenter
              }
            }
            MouseArea {
              id: tabMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: if (win.service) win.service.showView(tab.modelData.view)
            }
          }
        }
        Item { width: Math.max(0, tabs.width - tabsFixed.width); height: 1 }
      }

      Expanded {
        id: expandedContent
        width: win.expandedW
        pal: win.pal
        fontFamily: win.fontFamily
        padX: 20
        padY: 10
        spec: win.currentSpec
      }
    }

    // Fixar e fechar, no canto do expandido.
    Row {
      id: tabsFixed
      visible: win.presentation === "expanded"
      opacity: win.contentOpacity
      anchors.right: parent.right
      anchors.rightMargin: 14
      y: 10
      spacing: 4
      Repeater {
        model: [
          { icon: "sigil", tip: "pin" },
          { icon: "close", tip: "close" }
        ]
        Rectangle {
          id: cornerBtn
          required property var modelData
          readonly property bool isPin: modelData.tip === "pin"
          readonly property bool on: isPin && win.engine && win.engine.pinned
          width: 24; height: 24; radius: 12
          color: cornerMouse.pressed ? Qt.rgba(win.pal.accent.r, win.pal.accent.g, win.pal.accent.b, 0.45)
            : on ? Qt.rgba(win.pal.gold.r, win.pal.gold.g, win.pal.gold.b, 0.25)
            : cornerMouse.containsMouse ? Qt.rgba(win.pal.bone.r, win.pal.bone.g, win.pal.bone.b, 0.1) : "transparent"
          border.width: on ? 1 : 0
          border.color: win.pal.gold
          Icon {
            anchors.centerIn: parent
            name: cornerBtn.modelData.icon
            size: 13
            color: cornerBtn.on ? win.pal.gold : win.pal.bone
          }
          MouseArea {
            id: cornerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (!win.engine) return
              if (cornerBtn.isPin) win.engine.togglePin()
              else win.engine.collapse()
            }
          }
        }
      }
    }

    // Hover que os botões internos não roubam (HoverHandler, não MouseArea).
    HoverHandler {
      id: shapeHover
      onHoveredChanged: win.hoverChanged(hovered)
    }

    // Clique no fundo da ilha (botões internos ficam com os próprios cliques).
    MouseArea {
      anchors.fill: parent
      z: -1
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      cursorShape: Qt.PointingHandCursor
      onClicked: function(mouse) {
        if (!win.engine) return
        openTimer.stop()
        if (mouse.button === Qt.MiddleButton) { win.engine.collapse(); return }
        if (mouse.button === Qt.RightButton) {
          if (win.presentation === "idle" && win.service) win.service.cycleClockFormat()
          else win.engine.collapse()
          return
        }
        if (win.presentation === "expanded") {
          // Primeiro clique fixa; com ela fixada, clique no fundo fecha.
          if (win.engine.pinned) win.engine.collapse()
          else win.engine.togglePin()
        } else win.openDefault(true)
      }
    }
  }

  // ---- cápsula destacada (split)
  Rectangle {
    id: capsule
    x: shape.x + shape.width + win.capsuleGap
    y: win.topY
    height: win.compactH
    width: Math.max(0, capS.value)
    radius: height / 2
    visible: width > 1 && win.presentation !== "expanded"
    opacity: Math.min(1, capS.value / Math.max(1, win.capsuleW * 0.6))
    color: shape.color
    border.width: 1
    border.color: shape.border.color
    clip: true
    Row {
      id: capsuleRow
      anchors.centerIn: parent
      spacing: Math.round(6 * win.f + 1)
      Slot {
        anchors.verticalCenter: parent.verticalCenter
        spec: win.secondary ? (win.secondary.minimal || (win.secondary.compact ? win.secondary.compact.leading : null)) : null
        pal: win.pal
        size: Math.round(win.slotSize * 0.9)
        fontFamily: win.fontFamily
        maxTextWidth: 40
      }
      Slot {
        anchors.verticalCenter: parent.verticalCenter
        spec: win.secondary && !win.secondary.minimal && win.secondary.compact ? win.secondary.compact.trailing : null
        pal: win.pal
        size: Math.round(win.slotSize * 0.8)
        fontFamily: win.fontFamily
        fontSize: Style.font.bodySmall
        maxTextWidth: 34
      }
    }
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: if (win.engine && win.secondary) { win.service.view = "activity"; win.engine.expand(win.secondary.id, true) }
    }
  }

  // ------------------------------------------------------ interação
  function openDefault(pin) {
    if (!engine || !service) return
    if (primary) { service.view = "activity"; engine.expand(primary.id, pin) }
    else { service.view = "center"; engine.expand("", pin) }
  }
  function hoverChanged(h) {
    if (!engine) return
    engine.hovered = h
    if (h) {
      closeTimer.stop()
      if (service && service.expandOnHover && presentation !== "expanded") openTimer.restart()
    } else {
      openTimer.stop()
      if (presentation === "expanded" && !engine.pinned) closeTimer.restart()
    }
  }
  Timer {
    id: openTimer
    interval: Motion.timing.hoverOpen
    onTriggered: if (win.presentation !== "expanded") win.openDefault(false)
  }
  Timer {
    id: closeTimer
    interval: Motion.timing.hoverClose
    onTriggered: if (win.engine && !win.engine.pinned && !win.engine.hovered && win.engine.alertId === "") win.engine.collapse()
  }
}
