.pragma library

// Números do islandcn (docs/guides/motion), por transição de borda.
// response em segundos, dampingFraction = zeta.
var springs = {
  appear:   { response: 0.483, damping: 0.62 },
  expand:   { response: 0.517, damping: 0.824 },
  expandH:  { response: 0.497, damping: 0.825 },
  press:    { response: 0.387, damping: 0.792 },
  collapse: { response: 0.479, damping: 0.894 },
  collapseH:{ response: 0.453, damping: 0.928 },
  dismiss:  { response: 0.442, damping: 0.97 },
  split:    { response: 0.505, damping: 0.815 },
  unsplit:  { response: 0.5,   damping: 0.74 },
  progress: { response: 0.97,  damping: 0.74 },
  resize:   { response: 0.5,   damping: 0.86 }
}

var timing = {
  alertHold: 6000,          // motion.alertHold
  alertContentDelay: 120,   // motion.alertContentDelay
  groupHandoff: 1458,       // motion.group.handoff
  groupWindow: 6014,        // motion.group.window
  hoverOpen: 260,
  hoverClose: 900
}

// Transição de borda a partir do par (anterior -> nova) de apresentações.
function transitionFor(from, to, pressed) {
  if (from === to) return "resize"
  if (to === "expanded") return pressed ? "press" : "expand"
  if (from === "expanded") return "collapse"
  if (from === "idle") return "appear"
  if (to === "idle") return "dismiss"
  if (to === "split") return "split"
  if (from === "split") return "unsplit"
  return "resize"
}
