import QtQuick
import QtQuick.Shapes
import qs.Commons
import "../engine"

// Desenha um descritor de slot de atividade. Kinds:
//   icon {icon, tone, pulse}      art {url, icon}       text {text, tone, bold}
//   elapsed {since}               countdown {until}     bars {active, tone}
//   ring {value, tone}            spinner {icon, tone}  dot {tone}
//   count {icon, n, tone}
// Todo texto é Text.PlainText: conteúdo de notificação nunca vira rich text.
Item {
  id: root
  property var spec: null
  property var pal: null
  property real size: 16
  property real maxTextWidth: 160
  property string fontFamily: Style.font.family
  property real fontSize: Style.font.body

  readonly property string kind: spec && spec.kind ? String(spec.kind) : ""
  readonly property color toneColor: pal ? pal.tone(spec && spec.tone ? spec.tone : (kind === "text" || kind === "elapsed" || kind === "countdown" ? "bone" : "accent")) : "white"

  implicitWidth: loader.item ? loader.item.width : 0
  implicitHeight: size
  width: implicitWidth
  height: size
  visible: kind !== ""

  function two(n) { return (n < 10 ? "0" : "") + n }
  function clockText(seconds) {
    seconds = Math.max(0, Math.floor(seconds))
    var h = Math.floor(seconds / 3600), m = Math.floor((seconds % 3600) / 60), s = seconds % 60
    return h > 0 ? h + ":" + two(m) + ":" + two(s) : two(m) + ":" + two(s)
  }

  property real now: Date.now()
  Timer {
    running: root.visible && (root.kind === "elapsed" || root.kind === "countdown")
    interval: 1000
    repeat: true
    triggeredOnStart: true
    onTriggered: root.now = Date.now()
  }

  Loader {
    id: loader
    anchors.verticalCenter: parent.verticalCenter
    sourceComponent: {
      switch (root.kind) {
      case "icon": return iconC
      case "art": return artC
      case "text": return textC
      case "elapsed": return textC
      case "countdown": return textC
      case "bars": return barsC
      case "ring": return ringC
      case "spinner": return spinnerC
      case "dot": return dotC
      case "count": return countC
      default: return null
      }
    }
  }

  Component {
    id: iconC
    Icon {
      name: root.spec.icon || ""
      size: root.size
      color: root.toneColor
      implicitWidth: root.size
      SequentialAnimation on opacity {
        running: root.spec.pulse === true && Style.duration(100) > 0
        loops: Animation.Infinite
        NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
      }
    }
  }

  Component {
    id: artC
    Item {
      implicitWidth: root.size
      width: root.size
      height: root.size
      Rectangle {
        id: artFrame
        anchors.fill: parent
        radius: Math.round(root.size * 0.24)
        color: root.pal ? root.pal.deep : "#1c0a0a"
        clip: true
        Image {
          id: art
          anchors.fill: parent
          source: root.spec.url || ""
          fillMode: Image.PreserveAspectCrop
          sourceSize.width: Math.round(root.size * 2 * Screen.devicePixelRatio)
          sourceSize.height: Math.round(root.size * 2 * Screen.devicePixelRatio)
          asynchronous: true
          visible: status === Image.Ready
        }
        Icon {
          anchors.centerIn: parent
          visible: art.status !== Image.Ready
          name: root.spec.icon || "note"
          size: root.size * 0.62
          color: root.pal ? root.pal.accent : "white"
        }
      }
    }
  }

  Component {
    id: textC
    Text {
      textFormat: Text.PlainText
      text: root.kind === "elapsed" ? root.clockText((root.now - Number(root.spec.since || root.now)) / 1000)
        : root.kind === "countdown" ? root.clockText((Number(root.spec.until || root.now) - root.now) / 1000)
        : String(root.spec.text || "")
      color: root.toneColor
      font.family: root.fontFamily
      font.pixelSize: root.fontSize
      font.bold: root.spec.bold === true || root.kind !== "text"
      font.features: { "tnum": 1 }
      elide: Text.ElideRight
      maximumLineCount: 1
      width: Math.min(Math.ceil(implicitWidth), root.maxTextWidth)
    }
  }

  Component {
    id: barsC
    Bars {
      barHeight: root.size * 0.82
      active: root.spec.active !== false
      color: root.toneColor
    }
  }

  Component {
    id: ringC
    Item {
      implicitWidth: root.size
      width: root.size
      height: root.size
      Spring {
        id: fill
        target: Math.max(0, Math.min(1, Number(root.spec.value || 0)))
        response: 0.97
        dampingFraction: 0.74
        instant: Style.duration(100) === 0
      }
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeColor: Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, 0.25)
          strokeWidth: Math.max(2, root.size * 0.14)
          fillColor: "transparent"
          PathAngleArc { centerX: root.size / 2; centerY: root.size / 2; radiusX: root.size / 2 - 2; radiusY: root.size / 2 - 2; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
          strokeColor: root.toneColor
          strokeWidth: Math.max(2, root.size * 0.14)
          capStyle: ShapePath.RoundCap
          fillColor: "transparent"
          PathAngleArc { centerX: root.size / 2; centerY: root.size / 2; radiusX: root.size / 2 - 2; radiusY: root.size / 2 - 2; startAngle: -90; sweepAngle: 360 * fill.value }
        }
      }
    }
  }

  Component {
    id: spinnerC
    Icon {
      name: root.spec.icon || "eclipse"
      size: root.size
      color: root.toneColor
      implicitWidth: root.size
      RotationAnimation on rotation {
        running: Style.duration(100) > 0
        loops: Animation.Infinite
        from: 0; to: 360; duration: 2400
      }
    }
  }

  Component {
    id: dotC
    Rectangle {
      implicitWidth: Math.round(root.size * 0.42)
      width: implicitWidth
      height: width
      radius: width / 2
      color: root.toneColor
    }
  }

  Component {
    id: countC
    Row {
      spacing: Math.round(root.size * 0.2)
      Icon {
        name: root.spec.icon || "egg"
        size: root.size
        color: root.toneColor
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        textFormat: Text.PlainText
        text: String(root.spec.n === undefined ? "" : root.spec.n)
        color: root.pal ? root.pal.bone : "white"
        font.family: root.fontFamily
        font.pixelSize: root.fontSize
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
      }
    }
  }
}
