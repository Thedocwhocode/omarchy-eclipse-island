import QtQuick

// Mola criticamente parametrizada como no islandcn: `response` (período, em
// segundos) e `dampingFraction` (zeta). Integra um oscilador harmônico
// amortecido a cada quadro, então uma interrupção mantém valor E velocidade,
// como o engine original. `instant` pula direto para o alvo (animações
// desligadas em `omarchy toggle animations`).
QtObject {
  id: spring

  property real target: 0
  property real value: target
  property real velocity: 0
  property real response: 0.5
  property real dampingFraction: 0.82
  property bool instant: false
  readonly property bool settled: Math.abs(target - value) < 0.05 && Math.abs(velocity) < 0.5

  function snap() {
    value = target
    velocity = 0
  }

  onTargetChanged: if (instant) snap()
  onInstantChanged: if (instant) snap()

  property FrameAnimation driver: FrameAnimation {
    running: !spring.instant && !spring.settled
    onTriggered: {
      // Passos fixos de no máximo 1/240 s: estável mesmo com quadros longos.
      var dt = Math.min(frameTime, 0.064)
      var omega = 2 * Math.PI / Math.max(0.05, spring.response)
      var zeta = spring.dampingFraction
      var x = spring.value, v = spring.velocity, t = spring.target
      var steps = Math.max(1, Math.ceil(dt / (1 / 240)))
      var h = dt / steps
      for (var i = 0; i < steps; i++) {
        var a = -omega * omega * (x - t) - 2 * zeta * omega * v
        v += a * h
        x += v * h
      }
      spring.velocity = v
      spring.value = x
      if (spring.settled) spring.snap()
    }
  }
}
