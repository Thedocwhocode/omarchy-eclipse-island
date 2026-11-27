import QtQuick
import qs.Commons
import qs.Ui

// Lugar da ilha na barra. A ilha em si é desenhada pelo serviço numa camada
// por cima da barra (ui/Surface.qml); aqui só se reserva a largura atual,
// para os vizinhos do centro não ficarem por baixo, e se repassam os ajustes.
BarWidget {
  id: root
  moduleName: "io.github.thedocwhocode.eclipse-island"

  readonly property var service: bar && bar.shell && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("io.github.thedocwhocode.eclipse-island") : null

  implicitHeight: barSize
  implicitWidth: vertical ? barSize : (service ? service.compactSpan : 160) + Style.space(8)

  Behavior on implicitWidth {
    NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }

  function push() { if (service) service.settings = root.settings }
  onSettingsChanged: push()
  onServiceChanged: push()
  Component.onCompleted: push()
}
