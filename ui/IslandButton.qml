import QtQuick
import qs.Commons

// Botão em cápsula do expanded: borda e preenchimento na cor do tom,
// cede um pouco ao ser pressionado (como o Button do shell).
Rectangle {
  id: root
  property string label: ""
  property string icon: ""
  property string tone: "bone"
  property var pal: null
  property string fontFamily: Style.font.family
  signal activated()

  readonly property color toneColor: pal ? pal.tone(tone) : "white"
  implicitHeight: 28
  implicitWidth: label === "" ? implicitHeight + 14 : Math.ceil(labelMetrics.advanceWidth) + 30 + (icon !== "" ? 20 : 0)
  radius: height / 2
  color: Qt.rgba(toneColor.r, toneColor.g, toneColor.b, mouse.pressed ? 0.32 : mouse.containsMouse ? 0.24 : 0.14)
  border.width: 1
  border.color: Qt.rgba(toneColor.r, toneColor.g, toneColor.b, 0.6)
  property real bump: 1
  scale: (mouse.pressed ? 0.92 : 1) * bump
  Behavior on scale { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }

  // Confirmação do clique: um flash na cor do tom e um pequeno pulo.
  Rectangle {
    id: flash
    anchors.fill: parent
    radius: parent.radius
    color: root.pal ? root.pal.gold : "gold"
    opacity: 0
  }
  SequentialAnimation {
    id: confirm
    ParallelAnimation {
      NumberAnimation { target: flash; property: "opacity"; from: 0.55; to: 0; duration: Style.duration(380); easing.type: Easing.OutCubic }
      SequentialAnimation {
        NumberAnimation { target: root; property: "bump"; to: 1.06; duration: Style.duration(90); easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "bump"; to: 1; duration: Style.duration(160); easing.type: Easing.OutCubic }
      }
    }
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 6
    Icon {
      visible: root.icon !== ""
      name: root.icon
      size: 14
      color: pal ? pal.bone : "white"
      anchors.verticalCenter: parent.verticalCenter
    }
    Text {
      visible: root.label !== ""
      textFormat: Text.PlainText
      text: root.label
      color: pal ? pal.bone : "white"
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
      font.bold: true
      elide: Text.ElideRight
      width: Math.min(implicitWidth, root.width - 24 - (root.icon !== "" ? 20 : 0))
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  TextMetrics {
    id: labelMetrics
    text: root.label
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    font.bold: true
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: { confirm.restart(); root.activated() }
  }
}
