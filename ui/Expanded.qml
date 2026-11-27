import QtQuick
import QtQuick.Layouts
import qs.Commons

// Conteúdo do estado expandido: linha de cima com leading / título+corpo /
// trailing e, embaixo, a faixa `bottom` (progresso, botões ou lista).
//   bottom: { kind: "progress", value, left, right }
//         | { kind: "buttons", items: [{ label, icon, tone, action }] }
//         | { kind: "list", items: [string] }
//   controls: [{ label, icon, tone, action }]  (linha de botões, depois do bottom)
//   sections: [ { kind: "zones", items: [{ name, time, day }] }
//             | { kind: "line", icon, text, tone }
//             | { kind: "toggles", columns, items: [{ label, icon, active, action }] }
//             | { kind: "tracks", items: [{ title, folder }], current, empty, onPick(index) } ]
Item {
  id: root
  property var spec: ({})
  property var pal: null
  property string fontFamily: Style.font.family
  property real padX: 18
  property real padY: 14

  readonly property var bottomSpec: spec && spec.bottom ? spec.bottom : null
  implicitHeight: column.implicitHeight + padY * 2

  ColumnLayout {
    id: column
    x: root.padX
    y: root.padY
    width: root.width - root.padX * 2
    spacing: 10

    RowLayout {
      Layout.fillWidth: true
      spacing: 12

      Slot {
        Layout.alignment: Qt.AlignTop
        spec: root.spec ? root.spec.leading : null
        pal: root.pal
        size: 38
        visible: spec !== null && spec !== undefined
      }

      ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        Text {
          Layout.fillWidth: true
          textFormat: Text.PlainText
          text: String(root.spec && root.spec.title ? root.spec.title : "")
          visible: text !== ""
          color: root.pal ? root.pal.bone : "white"
          font.family: root.fontFamily
          font.pixelSize: Style.font.title
          font.bold: true
          elide: Text.ElideRight
          maximumLineCount: 1
        }
        Text {
          Layout.fillWidth: true
          textFormat: Text.PlainText
          text: String(root.spec && root.spec.subtitle ? root.spec.subtitle : "")
          visible: text !== ""
          color: root.pal ? root.pal.dim : "gray"
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight
          maximumLineCount: 1
        }
        Text {
          Layout.fillWidth: true
          textFormat: Text.PlainText
          text: String(root.spec && root.spec.body ? root.spec.body : "").slice(0, 400)
          visible: text !== ""
          color: root.pal ? root.pal.bone : "white"
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
          wrapMode: Text.Wrap
          elide: Text.ElideRight
          maximumLineCount: 3
        }
      }

      Slot {
        Layout.alignment: Qt.AlignTop
        spec: root.spec ? root.spec.trailing : null
        pal: root.pal
        size: 18
        fontSize: Style.font.bodySmall
        visible: spec !== null && spec !== undefined
      }
    }

    // ---- bottom: progresso
    ColumnLayout {
      Layout.fillWidth: true
      visible: root.bottomSpec !== null && root.bottomSpec.kind === "progress"
      spacing: 4
      Rectangle {
        Layout.fillWidth: true
        height: 4
        radius: 2
        color: root.pal ? Qt.rgba(root.pal.bone.r, root.pal.bone.g, root.pal.bone.b, 0.15) : "#333"
        Rectangle {
          height: parent.height
          radius: 2
          width: parent.width * Math.max(0, Math.min(1, root.bottomSpec && root.bottomSpec.value !== undefined ? Number(root.bottomSpec.value) : 0))
          color: root.pal ? root.pal.accent : "red"
          Behavior on width { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
        }
      }
      RowLayout {
        Layout.fillWidth: true
        Text {
          textFormat: Text.PlainText
          text: String(root.bottomSpec && root.bottomSpec.left ? root.bottomSpec.left : "")
          color: root.pal ? root.pal.dim : "gray"
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        Item { Layout.fillWidth: true }
        Text {
          textFormat: Text.PlainText
          text: String(root.bottomSpec && root.bottomSpec.right ? root.bottomSpec.right : "")
          color: root.pal ? root.pal.dim : "gray"
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }

    // ---- bottom: botões
    RowLayout {
      Layout.fillWidth: true
      visible: root.bottomSpec !== null && root.bottomSpec.kind === "buttons"
      spacing: 8
      Repeater {
        model: root.bottomSpec && root.bottomSpec.kind === "buttons" ? root.bottomSpec.items : []
        IslandButton {
          required property var modelData
          label: String(modelData.label || "")
          icon: String(modelData.icon || "")
          tone: String(modelData.tone || "bone")
          pal: root.pal
          fontFamily: root.fontFamily
          Layout.fillWidth: !!modelData.label
          onActivated: if (typeof modelData.action === "function") modelData.action()
        }
      }
    }

    // ---- seções (central de controle do idle)
    Repeater {
      model: root.spec && root.spec.sections ? root.spec.sections : []
      Loader {
        required property var modelData
        Layout.fillWidth: true
        sourceComponent: modelData.kind === "zones" ? zonesC : modelData.kind === "line" ? lineC
          : modelData.kind === "toggles" ? togglesC : modelData.kind === "tracks" ? tracksC : null
        property var section: modelData
      }
    }

    // ---- controles
    RowLayout {
      Layout.fillWidth: true
      visible: !!(root.spec && root.spec.controls && root.spec.controls.length > 0)
      spacing: 8
      Item { Layout.fillWidth: true; visible: root.spec && root.spec.controlsCentered === true }
      Repeater {
        model: root.spec && root.spec.controls ? root.spec.controls : []
        IslandButton {
          required property var modelData
          label: String(modelData.label || "")
          icon: String(modelData.icon || "")
          tone: String(modelData.tone || "bone")
          pal: root.pal
          fontFamily: root.fontFamily
          Layout.fillWidth: label !== "" && root.spec.controlsCentered !== true
          onActivated: if (typeof modelData.action === "function") modelData.action()
        }
      }
      Item { Layout.fillWidth: true; visible: root.spec && root.spec.controlsCentered === true }
    }

    // ---- bottom: lista
    ColumnLayout {
      Layout.fillWidth: true
      visible: root.bottomSpec !== null && root.bottomSpec.kind === "list"
      spacing: 3
      Repeater {
        model: root.bottomSpec && root.bottomSpec.kind === "list" ? root.bottomSpec.items.slice(0, 5) : []
        Text {
          required property var modelData
          Layout.fillWidth: true
          textFormat: Text.PlainText
          text: String(modelData)
          color: root.pal ? root.pal.bone : "white"
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight
        }
      }
    }
  }

  Component {
    id: zonesC
    Row {
      id: zonesRow
      readonly property var items: parent && parent.section ? parent.section.items : []
      spacing: 0
      width: parent ? parent.width : 0
      Repeater {
        model: zonesRow.items
        Column {
          required property var modelData
          width: zonesRow.width / Math.max(1, zonesRow.items.length)
          spacing: 1
          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: String(modelData.time || "")
            color: root.pal ? root.pal.bone : "white"
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            font.bold: true
          }
          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: String(modelData.name || "") + (modelData.day ? " · " + modelData.day : "")
            color: root.pal ? root.pal.dim : "gray"
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
          }
        }
      }
    }
  }

  Component {
    id: lineC
    Row {
      readonly property var section: parent ? parent.section : null
      spacing: 8
      Icon {
        name: section && section.icon ? section.icon : ""
        visible: name !== ""
        size: 18
        color: root.pal ? root.pal.tone(section && section.tone ? section.tone : "accent") : "white"
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        textFormat: Text.PlainText
        text: String(section && section.text ? section.text : "")
        color: root.pal ? root.pal.bone : "white"
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
        width: Math.min(implicitWidth, root.width - root.padX * 2 - 30)
        anchors.verticalCenter: parent.verticalCenter
      }
    }
  }

  Component {
    id: togglesC
    GridLayout {
      readonly property var section: parent ? parent.section : null
      width: parent ? parent.width : 0
      columns: section && section.columns ? section.columns : 4
      columnSpacing: 6
      rowSpacing: 6
      Repeater {
        model: section ? section.items : []
        IslandButton {
          required property var modelData
          Layout.fillWidth: true
          label: String(modelData.label || "")
          icon: String(modelData.icon || "")
          tone: modelData.active ? "gold" : "bone"
          pal: root.pal
          fontFamily: root.fontFamily
          onActivated: if (typeof modelData.action === "function") modelData.action()
        }
      }
    }
  }

  Component {
    id: tracksC
    Item {
      readonly property var trackSec: parent ? parent.section : null
      width: parent ? parent.width : 0
      implicitHeight: trackSec && trackSec.items.length > 0 ? Math.min(6, trackSec.items.length) * 28 : 40

      Text {
        anchors.centerIn: parent
        visible: !trackSec || trackSec.items.length === 0
        textFormat: Text.PlainText
        text: trackSec && trackSec.empty ? String(trackSec.empty) : ""
        color: root.pal ? root.pal.dim : "gray"
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
      }

      ListView {
        id: trackList
        anchors.fill: parent
        clip: true
        model: trackSec ? trackSec.items : []
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: trackSec && trackSec.current !== undefined ? trackSec.current : -1
        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
        delegate: Rectangle {
          id: row
          required property var modelData
          required property int index
          readonly property bool isCurrent: trackSec && trackSec.current === index
          width: trackList.width
          height: 28
          radius: 8
          color: rowMouse.pressed ? Qt.rgba(root.pal.accent.r, root.pal.accent.g, root.pal.accent.b, 0.35)
            : isCurrent ? Qt.rgba(root.pal.accent.r, root.pal.accent.g, root.pal.accent.b, 0.18)
            : rowMouse.containsMouse ? Qt.rgba(root.pal.bone.r, root.pal.bone.g, root.pal.bone.b, 0.07) : "transparent"
          Row {
            anchors.verticalCenter: parent.verticalCenter
            x: 8
            spacing: 8
            width: parent.width - 16
            Icon {
              name: row.isCurrent ? "note" : ""
              size: 14
              color: root.pal ? root.pal.accent : "red"
              anchors.verticalCenter: parent.verticalCenter
              visible: row.isCurrent
            }
            Text {
              visible: !row.isCurrent
              width: 14
              textFormat: Text.PlainText
              text: String(row.index + 1)
              color: root.pal ? root.pal.dim : "gray"
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              horizontalAlignment: Text.AlignRight
              anchors.verticalCenter: parent.verticalCenter
            }
            Text {
              width: parent.width - 30 - folderText.width
              textFormat: Text.PlainText
              text: String(row.modelData.title || "")
              color: row.isCurrent ? root.pal.accent : root.pal.bone
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              font.bold: row.isCurrent
              elide: Text.ElideRight
              anchors.verticalCenter: parent.verticalCenter
            }
            Text {
              id: folderText
              width: Math.min(implicitWidth, 140)
              textFormat: Text.PlainText
              text: String(row.modelData.folder || "")
              color: root.pal ? root.pal.dim : "gray"
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
              anchors.verticalCenter: parent.verticalCenter
            }
          }
          MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (trackSec && typeof trackSec.onPick === "function") trackSec.onPick(row.index)
          }
        }
      }
    }
  }
}
