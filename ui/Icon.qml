import QtQuick
import Quickshell
import Quickshell.Io

// Ícone do tema Eclipse. Os SVGs são brancos; aqui o branco é trocado pela
// cor pedida e o resultado entra como data URL, nítido em qualquer cor.
//
// Personalização: um SVG com o mesmo nome em ~/.config/eclipse-island/icons/
// (branco #ffffff sobre transparente, viewBox 24) substitui o embutido.
Item {
  id: root
  property string name: ""
  property color color: "white"
  property real size: 16
  implicitWidth: size
  implicitHeight: size
  width: size
  height: size

  readonly property string dir: decodeURIComponent(String(Qt.resolvedUrl("../assets/icons/")).replace(/^file:\/\//, ""))
  readonly property string userDir: (Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/eclipse-island/icons/"
  readonly property bool validName: name !== "" && /^[a-z0-9-]+$/.test(name)
  property string userText: ""
  property string builtinText: ""
  readonly property string svgText: userText !== "" ? userText : builtinText

  function hex(c) {
    function h(v) { var s = Math.round(v * 255).toString(16); return s.length < 2 ? "0" + s : s }
    return "#" + h(c.r) + h(c.g) + h(c.b)
  }
  // Só aceita um SVG pequeno e sem script/links externos.
  function safe(t) {
    t = String(t || "")
    return t.length > 0 && t.length <= 20000 && /^\s*(<\?xml[^>]*>\s*)?<svg[\s>]/.test(t)
      && !/<script|href\s*=\s*["']?(https?:|file:)/i.test(t) ? t : ""
  }

  onNameChanged: { userText = ""; builtinText = "" }

  FileView {
    path: root.validName ? root.userDir + root.name + ".svg" : ""
    printErrors: false
    onLoaded: root.userText = root.safe(text())
  }
  FileView {
    path: root.validName ? root.dir + root.name + ".svg" : ""
    printErrors: false
    blockLoading: true
    onLoaded: root.builtinText = root.safe(text())
  }

  Image {
    anchors.fill: parent
    visible: root.svgText !== ""
    source: root.svgText !== ""
      ? "data:image/svg+xml;utf8," + encodeURIComponent(root.svgText.replace(/#ffffff/gi, root.hex(root.color)))
      : ""
    sourceSize.width: Math.round(root.size * Screen.devicePixelRatio)
    sourceSize.height: Math.round(root.size * Screen.devicePixelRatio)
    fillMode: Image.PreserveAspectFit
    opacity: root.color.a
    smooth: true
  }
}
