import QtQuick
import qs.Commons

// Indicador de atividade sonora: barras que respiram enquanto `active`.
// Não é medição de nível; para quando a mídia pausa.
Row {
  id: root
  property bool active: true
  property color color: "white"
  property real barHeight: 14
  property int count: 5
  spacing: Math.max(1, Math.round(barHeight * 0.14))
  height: barHeight

  readonly property var rest: [0.35, 0.7, 0.5, 0.85, 0.4, 0.6]

  Repeater {
    model: root.count
    Rectangle {
      id: bar
      required property int index
      width: Math.max(2, Math.round(root.barHeight * 0.17))
      radius: width / 2
      color: root.color
      anchors.verticalCenter: parent.verticalCenter
      property real level: root.rest[index % root.rest.length]
      height: Math.max(width, root.barHeight * level)

      SequentialAnimation on level {
        running: root.active && Style.duration(100) > 0
        loops: Animation.Infinite
        NumberAnimation { to: 1.0; duration: 260 + bar.index * 70; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.25 + 0.1 * (bar.index % 3); duration: 300 + bar.index * 50; easing.type: Easing.InOutSine }
      }
      Behavior on height {
        enabled: !root.active
        NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
      }
    }
  }
  onActiveChanged: if (!active) for (var i = 0; i < children.length; i++)
    if (children[i].level !== undefined) children[i].level = 0.3
}
